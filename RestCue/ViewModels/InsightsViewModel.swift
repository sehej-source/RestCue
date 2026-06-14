//
//  InsightsViewModel.swift
//  RestCue
//
//  ViewModel for the Insights screen — computes Pearson correlations between
//  nightly environmental conditions and anxiety scores, and generates a clinical summary.
//

import SwiftUI

// MARK: - InsightsViewModel

@Observable
class InsightsViewModel {
    
    // MARK: - Correlation Results
    
    /// Pearson r for nightly max temperature vs. anxiety score.
    var skinTempCorrelation: Double?
    
    /// Pearson r for nightly average heart rate vs. anxiety score.
    var heartRateCorrelation: Double?
    
    /// Pearson r for nightly minimum HRV vs. anxiety score.
    var hrvCorrelation: Double?
    
    // Hardware correlations
    var airQualityCorrelation: Double?
    var humidityCorrelation: Double?
    var roomTempCorrelation: Double?
    
    /// Total number of nights with paired environmental + anxiety data.
    var totalNights: Int = 0
    
    /// Generated clinical summary text from the CorrelationEngine.
    var clinicalSummary: String = ""
    
    /// Generated actionable AI suggestions based on the correlations.
    var aiSuggestions: String = ""
    
    /// Array of data points mapped for the Dual-Axis Trend Visualizer chart.
    var trendData: [TrendDataPoint] = []
    
    // MARK: - State
    
    var isLoading = false
    var useMockData: Bool
    
    /// Whether we have enough paired data points for a meaningful correlation (≥5).
    var hasEnoughData: Bool { totalNights >= 5 }
    
    // MARK: - Initialization
    
    init(useMockData: Bool = false) {
        self.useMockData = useMockData
    }
    
    // MARK: - Data Loading
    
    /// Loads nightly environmental aggregates, computes correlations, and generates
    /// the weekly clinical summary.
    func loadInsights() async {
        isLoading = true
        
        do {
            let aggregates: [(date: Date, roomTemp: Double, skinTemp: Double, minHRV: Double, avgHR: Double, avgBsecIaq: Double, avgHumidity: Double, avgVoc: Double, anxietyScore: Int)]
            
            if useMockData {
                // Build mock aggregates from mock check-ins + readings
                aggregates = generateMockAggregates()
            } else {
                // Fetch real paired data from Firebase
                aggregates = try await FirebaseManager.shared.fetchNightlyAggregates()
            }
            
            totalNights = aggregates.count
            
            trendData = aggregates.map { aggregate in
                TrendDataPoint(
                    date: aggregate.date,
                    anxietyScore: aggregate.anxietyScore,
                    roomTemp: aggregate.roomTemp,
                    skinTemp: aggregate.skinTemp,
                    hrv: aggregate.minHRV,
                    heartRate: aggregate.avgHR,
                    humidity: aggregate.avgHumidity,
                    bsecIaq: aggregate.avgBsecIaq,
                    voc: aggregate.avgVoc
                )
            }.sorted { $0.date < $1.date }
            
            guard hasEnoughData else {
                isLoading = false
                return
            }
            
            // Extract parallel arrays for the correlation engine
            let skinTemps = aggregates.map(\.skinTemp)
            let roomTemps = aggregates.map(\.roomTemp)
            let anxietyScores = aggregates.map { Double($0.anxietyScore) }
            
            // Gas maps to Heart Rate. Higher heart rate correlates with higher anxiety.
            let heartRates = aggregates.map { $0.avgHR }
            let hrvs = aggregates.map { $0.minHRV }
            
            // Compute Pearson correlations
            skinTempCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: skinTemps,
                anxietyScores: anxietyScores
            )
            
            heartRateCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: heartRates,
                anxietyScores: anxietyScores
            )
            
            hrvCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: hrvs,
                anxietyScores: anxietyScores
            )
            
            let bsecIaqs = aggregates.map { $0.avgBsecIaq }
            let humidities = aggregates.map { $0.avgHumidity }
            
            airQualityCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: bsecIaqs,
                anxietyScores: anxietyScores
            )
            
            humidityCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: humidities,
                anxietyScores: anxietyScores
            )
            
            roomTempCorrelation = CorrelationEngine.calculateCorrelation(
                envVariables: roomTemps,
                anxietyScores: anxietyScores
            )
            
            // Count high-anxiety nights (score > median)
            let sortedScores = aggregates.map(\.anxietyScore).sorted()
            let median = sortedScores[sortedScores.count / 2]
            let highAnxietyNights = aggregates.filter { $0.anxietyScore > median }.count
            
            // Generate clinical summary
            clinicalSummary = CorrelationEngine.generateClinicalSummary(
                tempCorrelation: skinTempCorrelation ?? 0,
                gasCorrelation: heartRateCorrelation ?? 0, // Using HR for the summary
                totalNights: totalNights,
                highAnxietyNights: highAnxietyNights
            )
            
            // Gather upcoming academic stressors
            var stressors: [String] = []
            if PreferencesManager.shared.calendarSyncEnabled {
                stressors.append(contentsOf: CalendarManager.shared.fetchUpcomingStressors())
            }
            if PreferencesManager.shared.canvasSyncEnabled {
                stressors.append(contentsOf: CanvasManager.shared.fetchUpcomingAssignments())
            }
            
            // Generate AI suggestions
            do {
                aiSuggestions = try await GroqService.shared.generateAcademicInsight(
                    tempCorrelation: skinTempCorrelation ?? 0,
                    hrCorrelation: heartRateCorrelation ?? 0,
                    hrvCorrelation: hrvCorrelation ?? 0,
                    upcomingStressors: stressors
                )
            } catch {
                // Fallback to local rule-based system if offline
                aiSuggestions = CorrelationEngine.generateAISuggestions(
                    tempCorrelation: skinTempCorrelation ?? 0,
                    hrCorrelation: heartRateCorrelation ?? 0,
                    hrvCorrelation: hrvCorrelation ?? 0
                )
            }
        } catch {
            clinicalSummary = "Unable to load insights: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Private Helpers
    
    /// Generates mock nightly aggregates by pairing mock check-ins with
    /// scenario-based environmental extremes.
    private func generateMockAggregates() -> [(date: Date, roomTemp: Double, skinTemp: Double, minHRV: Double, avgHR: Double, avgBsecIaq: Double, avgHumidity: Double, avgVoc: Double, anxietyScore: Int)] {
        let checkins = MockDataService.generateMockCheckins(days: 7)
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        // For each mock check-in, generate a plausible nightly aggregate
        return checkins.compactMap { checkin in
            guard let date = dateFormatter.date(from: checkin.checkinDate) else { return nil }
            
            let skinTempBase = 96.0 - Double(checkin.anxietyScore) * 0.2
            let roomTempBase = 70.0
            
            return (
                date: date,
                roomTemp: roomTempBase + Double.random(in: -2...2),
                skinTemp: skinTempBase + Double.random(in: -0.5...0.5),
                minHRV: 60.0 - Double.random(in: 0...5) * Double(checkin.anxietyScore), // HRV drops with anxiety
                avgHR: 65.0 + Double.random(in: 0...3) * Double(checkin.anxietyScore),
                avgBsecIaq: 50.0 + Double.random(in: 0...20) * Double(checkin.anxietyScore),
                avgHumidity: 45.0 + Double.random(in: -5...5),
                avgVoc: 30.0 - Double.random(in: 0...2) * Double(checkin.anxietyScore),
                anxietyScore: checkin.anxietyScore
            )
        }
    }
}
