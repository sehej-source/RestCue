//
//  HomeViewModel.swift
//  RestCue
//
//  ViewModel for the Home screen — loads the latest sensor reading
//  and orchestrates the sync → grounding flow when the user taps "I Feel Anxious".
//

import SwiftUI

// MARK: - HomeViewModel

@Observable
class HomeViewModel {
    
    // MARK: - Published State
    
    var latestSkinTemp: Double?
    var latestHRV: Double?
    var latestHeartRate: Double?
    var lastSyncTime: Date?
    var isLoading = false
    var isSyncing = false
    var errorMessage: String?
    var useMockData: Bool
    var activeAlerts: [AlertMessage] = []
    
    // Check Engine Light states
    enum StressRisk {
        case optimal, elevated, high
        
        var title: String {
            switch self {
            case .optimal: return "Baseline Stable"
            case .elevated: return "Elevated Stress"
            case .high: return "High Risk"
            }
        }
        
        var message: String {
            switch self {
            case .optimal: return "Your vitals are steady. Have a great day."
            case .elevated: return "Rising heart rate and sweat detected. Consider a 2-minute breathing break."
            case .high: return "Panic risk detected. Tap 'I Feel Anxious' for immediate support."
            }
        }
    }
    
    var stressRisk: StressRisk {
        guard let hr = latestHeartRate, let hrv = latestHRV else {
            return .optimal
        }
        // Low HRV and High HR = High Stress/Panic
        if hr > 100 || hrv < 25 { return .high }
        if hr > 80 || hrv < 40 { return .elevated }
        return .optimal
    }
    
    // MARK: - Initialization
    
    init(useMockData: Bool = false) {
        self.useMockData = useMockData
    }
    
    // MARK: - Data Loading
    
    /// Fetches the latest environmental reading to display room stats on the home screen.
    /// Uses mock data when hardware is unavailable, otherwise queries Firebase.
    func loadLatestData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            if useMockData {
                // Generate mock readings and take the most recent one
                let readings = MockDataService.generateMockReadings()
                if let latest = readings.last {
                    latestSkinTemp = latest.temperature
                    latestHRV = latest.humidity
                    latestHeartRate = latest.gasResistance
                    lastSyncTime = latest.date
                }
            } else {
                // Fetch from Apple HealthKit
                do {
                    try await HealthKitManager.shared.requestAuthorization()
                    let vitals = try await HealthKitManager.shared.fetchLatestVitals()
                    
                    latestSkinTemp = vitals.temp
                    latestHRV = vitals.hrv
                    latestHeartRate = vitals.heartRate
                    lastSyncTime = vitals.date ?? Date()
                } catch {
                    // Fallback to empty if HealthKit fails
                    self.errorMessage = "HealthKit Error: \(error.localizedDescription)"
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
        updateAlerts()
    }
    
    private func updateAlerts() {
        let risk = self.stressRisk
        
        // Prevent duplicate alerts within a short timeframe (e.g. 5 mins)
        if let last = activeAlerts.first, last.severity == (risk == .high ? AlertSeverity.critical : .concern), abs(last.date.timeIntervalSinceNow) < 300 {
            return
        }
        
        switch risk {
        case .optimal:
            break
        case .elevated:
            let alert = AlertMessage(date: Date(), title: "Elevated Heart Rate", message: "Rising heart rate detected.", severity: .concern)
            activeAlerts.insert(alert, at: 0)
        case .high:
            let alert = AlertMessage(date: Date(), title: "Critical Stress Warning", message: "Panic risk detected based on extreme HRV drops and Heart Rate spikes.", severity: .critical)
            activeAlerts.insert(alert, at: 0)
        }
        
        // Keep only top 10 alerts
        if activeAlerts.count > 10 {
            activeAlerts.removeLast(activeAlerts.count - 10)
        }
    }
    
    // MARK: - Sync & Grounding
    
    /// Syncs environmental data and generates a contextual grounding message.
    /// Returns the grounding message and the logs used to generate it,
    /// or nil if the process fails.
    func syncAndGenerateGrounding() async -> (message: String, logs: [EnvironmentalLog])? {
        isSyncing = true
        errorMessage = nil
        
        defer { isSyncing = false }
        
        do {
            let logs: [EnvironmentalLog]
            
            if useMockData {
                // Generate 4 hours of mock readings
                logs = MockDataService.generateMockReadings(hours: 4)
            } else {
                // Fetch last 4 hours from Firebase
                logs = try await FirebaseManager.shared.fetchRecentReadings(hours: 4)
            }
            
            // Run the grounding engine
            let message = GroundingEngine.generateContextualGrounding(from: logs)
            
            // Alert parent dashboard
            await FirebaseManager.shared.updateLiveStatus(isAnxious: true)
            
            return (message: message, logs: logs)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
