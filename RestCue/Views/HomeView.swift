//
//  HomeView.swift
//  RestCue
//
//  The calm daily home screen — displays current room stats, a time-based greeting,
//  and the central "I Feel Anxious" CTA that triggers the grounding flow.
//

import SwiftUI

// MARK: - HomeView

struct HomeView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    /// Controls navigation to the GroundingView.
    @Binding var showGrounding: Bool
    
    /// Controls presentation of the BreathingToolView.
    @State private var showBreathing: Bool = false
    
    /// The grounding message to pass to GroundingView.
    @State private var groundingMessage: String = ""
    
    /// Controls presentation of the AlertsView.
    @State private var showAlerts: Bool = false
    
    /// Controls presentation of the Personalization Questionnaire.
    @State private var showPersonalization: Bool = false
    
    /// Whether to use mock data, persisted across launches.
    @AppStorage("useMockData") private var useMockData = false
    
    /// Context Mode Engine
    @State private var modeManager = ModeManager.shared
    
    /// ViewModel for home screen data.
    @State private var viewModel: HomeViewModel
    
    // Animate glow on CTA
    @State private var isPulsing: Bool = false
    
    // Daily Mood state
    @AppStorage("dailyMood") private var dailyMood: String = ""
    
    let moods = ["😔", "😐", "🙂", "🤩"]
    
    // MARK: - Initialization
    
    init(showGrounding: Binding<Bool>) {
        self._showGrounding = showGrounding
        self._viewModel = State(initialValue: HomeViewModel())
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // 1. Header — greeting + date
                headerSection
                
                // 1.2 Personalization Banner
                if !prefs.hasCompletedCalibration {
                    personalizationBanner
                }
                
                // 1.5 Mood Check-in
                moodCheckInSection
                
                // 1.6 Sleep Mode Information
                if modeManager.currentMode == .sleep {
                    sleepEnvironmentSection
                }
                
                // 1.7 Check Engine Light
                earlyWarningSection
                
                // 2. Central CTA
                anxietyButton
                
                // Error message
                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(AppTheme.warmCoral)
                        .multilineTextAlignment(.center)
                }
                
                // 3. Live Vitals Card
                if prefs.appleWatchInsightsEnabled {
                    vitalsCard
                }
                
                // 3.2 Live Sensor Stream
                LiveSensorStreamView()
                
                // 3.5 Clinical Export
                clinicalExportSection
                
                // 4. Coping Tools Section
                copingToolsSection
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            viewModel.useMockData = useMockData
            await viewModel.loadLatestData()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
        .navigationDestination(isPresented: $showGrounding) {
            GroundingView(groundingMessage: groundingMessage)
        }
        .sheet(isPresented: $showBreathing) {
            BreathingToolView()
        }
        .sheet(isPresented: $showAlerts) {
            AlertsView(alerts: viewModel.activeAlerts)
        }
        .fullScreenCover(isPresented: $showPersonalization) {
            PersonalizationView()
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(timeBasedGreeting()), \(prefs.userName.isEmpty ? "Friend" : prefs.userName)")
                    .font(.title2.bold())
                    .foregroundStyle(modeManager.currentMode == .sleep ? .white : AppTheme.darkNavy)
                
                Text(Date().formattedFullDate)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            
            HStack(spacing: 12) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        if modeManager.currentMode == .sleep {
                            prefs.forceSleepMode = false
                            prefs.useSmartContext = false
                            modeManager.evaluateContext()
                        } else {
                            prefs.forceSleepMode = true
                            modeManager.evaluateContext()
                        }
                    }
                } label: {
                    Image(systemName: modeManager.currentMode == .sleep ? "moon.zzz.fill" : "moon")
                        .font(.title3)
                        .foregroundStyle(modeManager.currentMode == .sleep ? .white : AppTheme.secondaryText)
                        .padding(8)
                        .background(modeManager.currentMode == .sleep ? AppTheme.primaryBlue : AppTheme.iconCircleBg)
                        .clipShape(Circle())
                        // Optional gentle pulse if active
                        .scaleEffect(modeManager.currentMode == .sleep ? 1.05 : 1.0)
                }
                
                Button {
                    showAlerts = true
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "bell.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding(8)
                            .background(AppTheme.iconCircleBg)
                            .clipShape(Circle())
                        
                        // Badge if there are alerts
                        if !viewModel.activeAlerts.isEmpty {
                            Circle()
                                .fill(AppTheme.warmCoral)
                                .frame(width: 10, height: 10)
                                .offset(x: -2, y: 2)
                        }
                    }
                }
                
                NavigationLink(destination: SettingsView()) {
                    Image(systemName: "gearshape.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(8)
                        .background(AppTheme.iconCircleBg)
                        .clipShape(Circle())
                }
            }
        }
        .padding(.top, 12)
    }
    
    // MARK: - Mood Check-in
    
    private var moodCheckInSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How are you feeling?")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
            
            HStack(spacing: 16) {
                ForEach(moods, id: \.self) { mood in
                    Button {
                        withAnimation(.spring()) {
                            dailyMood = mood
                        }
                    } label: {
                        Text(mood)
                            .font(.system(size: 32))
                            .padding()
                            .background(
                                Circle()
                                    .fill(dailyMood == mood ? AppTheme.primaryBlue.opacity(0.15) : AppTheme.iconCircleBg)
                            )
                            .overlay(
                                Circle()
                                    .stroke(dailyMood == mood ? AppTheme.primaryBlue : Color.clear, lineWidth: 2)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Personalization Banner
    
    private var personalizationBanner: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .foregroundStyle(AppTheme.primaryBlue)
                Text("Personalize Your AI")
                    .font(.headline)
                    .foregroundStyle(AppTheme.darkNavy)
                Spacer()
            }
            
            Text("Tell us about your triggers and symptoms to get tailored support from your AI companion.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 12) {
                Button {
                    showPersonalization = true
                } label: {
                    Text("Start")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(AppTheme.primaryGradient)
                        .clipShape(Capsule())
                }
                
                Button {
                    withAnimation {
                        prefs.hasCompletedCalibration = true
                    }
                } label: {
                    Text("Skip for now")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                }
                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.cardWhite)
                .shadow(color: AppTheme.primaryBlue.opacity(0.1), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.primaryBlue.opacity(0.3), lineWidth: 1)
        )
    }
    
    // MARK: - Sleep Mode Information
    
    private var sleepEnvironmentSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.primaryBlue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sleep Mode Active")
                        .font(.headline)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text("Optimizing your environment for rest.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
            }
            
            // Sleep insights
            HStack(spacing: 12) {
                let tempStr = viewModel.latestSkinTemp != nil ? String(format: "%.1f°F", viewModel.latestSkinTemp!) : "68°F"
                sleepInsightCard(
                    icon: "thermometer.snowflake",
                    title: "Room Temp",
                    value: tempStr,
                    status: "Optimal"
                )
                
                sleepInsightCard(
                    icon: "wind",
                    title: "Air Quality",
                    value: "Good",
                    status: "Ventilated"
                )
            }
            
            // Wind down CTA
            Button {
                showBreathing = true
            } label: {
                HStack {
                    Image(systemName: "bed.double.fill")
                    Text("Start Wind Down Routine")
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .padding()
                .foregroundStyle(.white)
                .background(AppTheme.primaryBlue)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.primaryBlue.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppTheme.primaryBlue.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private func sleepInsightCard(icon: String, title: String, value: String, status: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(AppTheme.primaryBlue)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.darkNavy)
                
                Text(status)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.calmTeal)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Check Engine Light
    
    private var earlyWarningSection: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(warningColor.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: warningIcon)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(warningColor)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.stressRisk.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.darkNavy)
                
                Text(viewModel.stressRisk.message)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(color: warningColor.opacity(0.3), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(warningColor.opacity(0.5), lineWidth: 1)
        )
    }
    
    private var warningColor: Color {
        switch viewModel.stressRisk {
        case .optimal: return AppTheme.calmTeal
        case .elevated: return AppTheme.goldenAmber
        case .high: return AppTheme.warmCoral
        }
    }
    
    private var warningIcon: String {
        switch viewModel.stressRisk {
        case .optimal: return "checkmark.shield.fill"
        case .elevated: return "exclamationmark.triangle.fill"
        case .high: return "exclamationmark.octagon.fill"
        }
    }
    
    // MARK: - Anxiety CTA Button
    
    private var anxietyButton: some View {
        Button {
            Task {
                viewModel.useMockData = useMockData
                if let result = await viewModel.syncAndGenerateGrounding() {
                    groundingMessage = result.message
                    showGrounding = true
                }
            }
        } label: {
            HStack(spacing: 12) {
                if viewModel.isSyncing {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "heart.text.clipboard.fill")
                        .font(.system(size: 24, weight: .semibold))
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("I Feel Anxious")
                        .font(.title3.bold())
                    Text("Tap for immediate support")
                        .font(.caption)
                        .opacity(0.8)
                }
                Spacer()
                
                Image(systemName: "arrow.right.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white.opacity(0.8))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(
                ZStack {
                    AppTheme.primaryGradient
                    // Subtle glowing pulse
                    AppTheme.primaryBlue.opacity(isPulsing ? 0.3 : 0.0)
                        .blur(radius: isPulsing ? 20 : 0)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: AppTheme.primaryBlue.opacity(0.4), radius: isPulsing ? 20 : 10, x: 0, y: isPulsing ? 10 : 5)
        }
        .disabled(viewModel.isSyncing)
        .padding(.vertical, 8)
    }
    
    // MARK: - Live Vitals Card
    
    private var vitalsCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "applewatch")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("LIVE VITALS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.0)
                
                Spacer()
                
                // Last sync indicator
                if let syncTime = viewModel.lastSyncTime {
                    Text(syncTime, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            
            HStack(spacing: 0) {
                // Heart Rate column
                statColumn(
                    icon: "heart.fill",
                    iconColor: AppTheme.warmCoral,
                    value: viewModel.latestHeartRate?.heartRateString ?? "--",
                    label: "Heart Rate"
                )
                
                // Divider
                Rectangle()
                    .fill(AppTheme.subtleBorder)
                    .frame(width: 1, height: 60)
                
                // HRV column
                statColumn(
                    icon: "waveform.path.ecg",
                    iconColor: AppTheme.primaryBlue,
                    value: viewModel.latestHRV?.hrvString ?? "--",
                    label: "HRV"
                )
                
                // Divider
                Rectangle()
                    .fill(AppTheme.subtleBorder)
                    .frame(width: 1, height: 60)
                
                // Skin Temp column
                statColumn(
                    icon: "thermometer.sun.fill",
                    iconColor: AppTheme.goldenAmber,
                    value: viewModel.latestSkinTemp?.temperatureString ?? "--",
                    label: "Skin Temp"
                )
            }
        }
        .cardStyle()
    }
    
    private func statColumn(icon: String, iconColor: Color, value: String, label: String) -> some View {
        VStack(spacing: 8) {
            IconCircle(systemName: icon, color: iconColor, size: 38)
            
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.darkNavy)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Clinical Export Section
    
    private var clinicalExportSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("CLINICAL")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            NavigationLink(destination: ShareDataView()) {
                HStack(spacing: 16) {
                    IconCircle(systemName: "square.and.arrow.up", color: AppTheme.primaryBlue, size: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Export Data for Therapist")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.bodyText)
                        
                        Text("1-Click PDF or Secure Code")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
        .cardStyle()
    }
    
    // MARK: - Coping Tools Section
    
    private var copingToolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Coping Tools")
                .font(.headline)
                .foregroundStyle(AppTheme.darkNavy)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ResourceCard(
                        title: "Box Breathing",
                        subtitle: "Calm your nervous system",
                        iconName: "wind",
                        iconColor: AppTheme.calmTeal,
                        backgroundGradient: AppTheme.breathingGradient
                    ) {
                        showBreathing = true
                    }
                    
                    ResourceCard(
                        title: "5-4-3-2-1",
                        subtitle: "Grounding exercise",
                        iconName: "hand.raised.fill",
                        iconColor: AppTheme.primaryBlue,
                        backgroundGradient: AppTheme.primaryGradient
                    ) {
                        viewModel.useMockData = useMockData
                        Task {
                            if let result = await viewModel.syncAndGenerateGrounding() {
                                groundingMessage = result.message
                                showGrounding = true
                            }
                        }
                    }
                    
                    ResourceCard(
                        title: "Helpline",
                        subtitle: "Immediate assistance",
                        iconName: "phone.fill",
                        iconColor: AppTheme.warmCoral,
                        backgroundGradient: LinearGradient(colors: [AppTheme.warmCoral, Color(hex: "D85B40")], startPoint: .topLeading, endPoint: .bottomTrailing)
                    ) {
                        // Placeholder for dialer
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 4) // to accommodate shadows
            }
            .padding(.horizontal, -AppTheme.screenPadding) // bleed to edge
            .padding(.leading, AppTheme.screenPadding)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        HomeView(showGrounding: .constant(false))
    }
}
