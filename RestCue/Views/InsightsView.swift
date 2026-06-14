//
//  InsightsView.swift
//  RestCue
//
//  The weekly clinical insights screen — displays Pearson correlations
//  between environmental conditions and anxiety, plus a generated clinical summary.
//

import SwiftUI

// MARK: - InsightsView

struct InsightsView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    /// Whether to use mock data, persisted across launches.
    @AppStorage("useMockData") private var useMockData = false
    
    /// ViewModel for insights data.
    @State private var viewModel = InsightsViewModel()
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // 1. Header
                headerSection
                
                if viewModel.isLoading {
                    loadingState
                } else if !viewModel.hasEnoughData {
                    // Not enough data — encouragement card
                    insufficientDataCard
                } else {
                    // 2. Data Progress Card
                    dataProgressCard
                    
                    // 3. Trend Visualizer
                    if !viewModel.trendData.isEmpty {
                        TrendVisualizerView(
                            data: viewModel.trendData,
                            appleWatchInsightsEnabled: prefs.appleWatchInsightsEnabled
                        )
                    }
                    
                    // 4. Correlation Cards (side by side)
                    correlationCards
                    
                    // 5. Clinical Summary Card
                    clinicalSummaryCard
                    
                    // 6. AI Suggestions Card
                    aiSuggestionsCard
                }
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            viewModel.useMockData = useMockData
            await viewModel.loadInsights()
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Weekly Insights")
                .font(.title2.bold())
                .foregroundStyle(AppTheme.darkNavy)
            
            Text("Understanding your patterns")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
    }
    
    // MARK: - Loading State
    
    private var loadingState: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(AppTheme.primaryBlue)
                .scaleEffect(1.2)
            
            Text("Analyzing your data...")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    // MARK: - Data Progress Card
    
    private var dataProgressCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.lightBlue)
                    .frame(width: 44, height: 44)
                
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Data Collected")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.darkNavy)
                
                Text("\(viewModel.totalNights) days of data analyzed")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            
            Spacer()
            
            if viewModel.totalNights >= 5 {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(AppTheme.softGreen)
            }
        }
        .padding(16)
        .background(AppTheme.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
    
    // MARK: - Correlation Cards
    
    private var correlationCards: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                if prefs.appleWatchInsightsEnabled {
                    // Apple Watch Vitals
                    CorrelationCard(
                        title: "Skin Temp",
                        value: viewModel.skinTempCorrelation,
                        icon: "thermometer.sun.fill",
                        iconColor: AppTheme.goldenAmber
                    )
                    
                    CorrelationCard(
                        title: "HRV",
                        value: viewModel.hrvCorrelation,
                        icon: "waveform.path.ecg",
                        iconColor: AppTheme.primaryBlue
                    )
                    
                    CorrelationCard(
                        title: "Heart Rate",
                        value: viewModel.heartRateCorrelation,
                        icon: "heart.fill",
                        iconColor: AppTheme.warmCoral
                    )
                } else {
                    // Hardware Sensor Insights
                    CorrelationCard(
                        title: "Air Quality",
                        value: viewModel.airQualityCorrelation,
                        icon: "wind",
                        iconColor: AppTheme.calmTeal
                    )
                    
                    CorrelationCard(
                        title: "Room Temp",
                        value: viewModel.roomTempCorrelation,
                        icon: "thermometer.medium",
                        iconColor: AppTheme.goldenAmber
                    )
                    
                    CorrelationCard(
                        title: "Humidity",
                        value: viewModel.humidityCorrelation,
                        icon: "drop.fill",
                        iconColor: AppTheme.lightBlue
                    )
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
        }
    }
    
    // MARK: - Clinical Summary Card
    
    private var clinicalSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("CLINICAL SUMMARY")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.5)
                
                Spacer()
            }
            
            Text(viewModel.clinicalSummary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.bodyText)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .background(AppTheme.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
    
    // MARK: - AI Suggestions Card
    
    private var aiSuggestionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                
                Text("AI INSIGHTS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .tracking(1.5)
                
                Spacer()
            }
            
            Text(viewModel.aiSuggestions)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.95))
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .background(
            LinearGradient(colors: [AppTheme.primaryBlue, AppTheme.calmTeal], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: AppTheme.primaryBlue.opacity(0.3), radius: 15, x: 0, y: 10)
    }
    
    // MARK: - Insufficient Data Card
    
    private var insufficientDataCard: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(AppTheme.lightBlue)
                    .frame(width: 72, height: 72)
                
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(AppTheme.primaryBlue)
            }
            
            VStack(spacing: 8) {
                Text("Building Your Profile")
                    .font(.headline)
                    .foregroundStyle(AppTheme.darkNavy)
                
                Text("We need at least 5 nights of paired environmental and check-in data to reveal meaningful patterns. Keep using RestCue each morning — your insights will appear here soon.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            
            // Mini progress indicator
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { index in
                    Circle()
                        .fill(index < viewModel.totalNights ? AppTheme.primaryBlue : AppTheme.iconCircleBg)
                        .frame(width: 10, height: 10)
                        .animation(.spring(response: 0.3).delay(Double(index) * 0.1), value: viewModel.totalNights)
                }
                
                Text("\(viewModel.totalNights)/5 nights")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.leading, 4)
            }
        }
        .padding(.vertical, 12)
        .cardStyle()
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        InsightsView()
    }
}
