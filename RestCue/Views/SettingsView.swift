//
//  SettingsView.swift
//  RestCue
//
//  Settings screen with mock data controls, scenario picker,
//  app information, and data storage stats.
//

import SwiftUI
import FamilyControls

// MARK: - SettingsView

struct SettingsView: View {
    @Environment(PreferencesManager.self) private var prefs
    @Environment(\.dismiss) private var dismiss
    
    /// Whether to use mock data, persisted across launches.
    @AppStorage("useMockData") private var useMockData = false
    
    /// The selected mock scenario, persisted across launches.
    @AppStorage("mockScenario") private var mockScenarioRaw = MockScenario.stableBaseline.rawValue
    
    /// Number of stored readings (fetched on appear).
    @State private var readingsCount: Int = 0
    
    /// Number of stored check-ins (fetched on appear).
    @State private var checkinsCount: Int = 0
    
    @State private var parentLinkCode: String?
    
    /// Controls presentation of the Personalization Questionnaire.
    @State private var showPersonalization: Bool = false
    
    /// Screen Time Integrations
    @State private var screenTimeManager = ScreenTimeManager.shared
    @State private var isActivityPickerPresented = false
    
    /// Academic Integrations
    @State private var calendarManager = CalendarManager.shared
    @State private var canvasManager = CanvasManager.shared
    
    /// The currently selected mock scenario.
    private var selectedScenario: Binding<MockScenario> {
        Binding(
            get: { MockScenario(rawValue: mockScenarioRaw) ?? .stableBaseline },
            set: { mockScenarioRaw = $0.rawValue }
        )
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // Header
                headerSection
                
                // App Role (Role Switching Interface)
                roleSection
                
                // Caregiver Link (only shown in Child / Patient mode)
                if prefs.appRole == .child {
                    caregiverSection
                }
                
                // Personalization Section
                personalizationSection
                
                // Context Engine / Modes Section
                contextEngineSection
                
                // Integrations Section
                integrationsSection
                
                // Digital Wellbeing Section
                digitalWellbeingSection
                
                // Academic Integrations Section
                academicIntegrationsSection
                
                // Mock Data Section
                mockDataSection
                
                // Data Section
                dataSection
                
                // About Section
                aboutSection
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            await loadDataCounts()
        }
        .fullScreenCover(isPresented: $showPersonalization) {
            PersonalizationView()
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.darkNavy)
                
                Text("Configure your experience")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(8)
                    .background(AppTheme.iconCircleBg)
                    .clipShape(Circle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
    }
    
    // MARK: - Role Selection
    
    private var roleSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "person.badge.key.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("ACCOUNT ROLE")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Mode")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.bodyText)
                        
                        Text(prefs.appRole == .parent ? "Caregiver (Parent)" : "Patient (Child)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    
                    Spacer()
                    
                    Text(prefs.appRole == .parent ? "Caregiver" : "Patient")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.primaryBlue.opacity(0.1))
                        .foregroundStyle(AppTheme.primaryBlue)
                        .clipShape(Capsule())
                }
                
                if prefs.appRole == .parent {
                    if let target = prefs.targetDeviceId {
                        HStack {
                            Text("Linked Patient ID:")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                            Text(target)
                                .font(.caption.bold().monospaced())
                                .foregroundStyle(AppTheme.darkNavy)
                        }
                    }
                    
                    Button {
                        withAnimation {
                            prefs.targetDeviceId = nil
                            prefs.appRole = .unassigned
                        }
                    } label: {
                        Text("Unlink & Change Role")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.warmCoral)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                } else {
                    Button {
                        withAnimation {
                            prefs.appRole = .unassigned
                        }
                    } label: {
                        Text("Switch to Caregiver Mode")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.primaryBlue)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
            }
        }
        .cardStyle()
    }
    
    // MARK: - Caregiver Section
    
    private var caregiverSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.calmTeal)
                
                Text("CAREGIVER LINK")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.calmTeal)
                    .tracking(1.2)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Allow a parent or caregiver to securely monitor your environmental data and check-ins.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                
                if let code = parentLinkCode {
                    HStack {
                        Text(code)
                            .font(.title3.bold().monospaced())
                            .foregroundStyle(AppTheme.darkNavy)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.iconCircleBg)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.top, 8)
                } else {
                    Button {
                        Task {
                            if let code = try? await FirebaseManager.shared.generateParentLinkCode() {
                                await MainActor.run { parentLinkCode = code }
                            }
                        }
                    } label: {
                        Text("Generate Link Code")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.calmTeal)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 8)
                }
            }
        }
        .cardStyle()
    }
    
    // MARK: - Personalization Section
    
    private var personalizationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("AI PERSONALIZATION")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            Button {
                showPersonalization = true
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Retake Questionnaire")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.bodyText)
                        
                        Text("Update your triggers, symptoms, and coping preferences")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(.leading)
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
    
    // MARK: - Context Engine Section
    
    private var contextEngineSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("MODES & CONTEXT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            Toggle(isOn: Binding(
                get: { prefs.useSmartContext },
                set: { prefs.useSmartContext = $0 }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Smart Context")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Auto-switch to Sleep Mode based on time and location")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
            
            Divider()
                .padding(.vertical, 4)
            
            Toggle(isOn: Binding(
                get: { prefs.forceSleepMode },
                set: { prefs.forceSleepMode = $0 }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Force Sleep Mode")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Manually override and stay in Sleep Mode")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
        }
        .cardStyle()
    }
    
    // MARK: - Integrations Section
    
    private var integrationsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "applewatch")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("INTEGRATIONS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            Toggle(isOn: Binding(
                get: { prefs.appleWatchInsightsEnabled },
                set: { prefs.appleWatchInsightsEnabled = $0 }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Watch Insights")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Include live vitals like HRV and Heart Rate in Insights")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
        }
        .cardStyle()
    }
    
    // MARK: - Digital Wellbeing Section
    
    private var digitalWellbeingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "hourglass.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("DIGITAL WELLBEING")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            Toggle(isOn: Binding(
                get: { prefs.screenTimeEnabled },
                set: { newValue in
                    if newValue {
                        Task {
                            await screenTimeManager.requestAuthorization()
                        }
                    } else {
                        prefs.screenTimeEnabled = false
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Screen Time Sync")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Allow AI to correlate social media usage with anxiety")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
            
            if prefs.screenTimeEnabled {
                Divider()
                    .padding(.vertical, 4)
                
                Button {
                    isActivityPickerPresented = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Select Apps to Monitor")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.bodyText)
                            
                            Text("Choose which apps should trigger usage limits")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .familyActivityPicker(isPresented: $isActivityPickerPresented, selection: $screenTimeManager.activitySelection)
            }
        }
        .cardStyle()
        .animation(.spring, value: prefs.screenTimeEnabled)
    }
    
    // MARK: - Academic Integrations Section
    
    private var academicIntegrationsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("ACADEMIC INTEGRATIONS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            // Apple Calendar Toggle
            Toggle(isOn: Binding(
                get: { prefs.calendarSyncEnabled },
                set: { newValue in
                    if newValue {
                        Task {
                            _ = await calendarManager.requestAccess()
                        }
                    } else {
                        prefs.calendarSyncEnabled = false
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Calendar Sync")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Scan for upcoming exams and deadlines")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
            
            Divider()
                .padding(.vertical, 4)
            
            // Canvas LMS Toggle
            Toggle(isOn: Binding(
                get: { prefs.canvasSyncEnabled },
                set: { newValue in
                    if newValue {
                        Task {
                            _ = await canvasManager.simulateAuthorization()
                        }
                    } else {
                        prefs.canvasSyncEnabled = false
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Canvas LMS Sync")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    Text("Securely fetch syllabi and assignment dates")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .tint(AppTheme.primaryBlue)
        }
        .cardStyle()
        .animation(.spring, value: prefs.calendarSyncEnabled)
    }
    
    // MARK: - Mock Data Section
    
    private var mockDataSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section header
            HStack(spacing: 8) {
                Image(systemName: "testtube.2")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("DEVELOPER")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            // Mock data toggle
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mock Data Mode")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    
                    Text("Use simulated sensor data")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                
                Spacer()
                
                Toggle("", isOn: $useMockData)
                    .tint(AppTheme.primaryBlue)
                    .labelsHidden()
            }
            
            // Scenario picker (shown only when mock mode is on)
            if useMockData {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Scenario")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.bodyText)
                    
                    Picker("Scenario", selection: selectedScenario) {
                        ForEach(MockScenario.allCases) { scenario in
                            Text(scenario.rawValue)
                                .tag(scenario)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppTheme.primaryBlue)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Divider()
                    .padding(.vertical, 4)
                
                Button {
                    Task {
                        do {
                            try await HealthKitManager.shared.requestAuthorization()
                        } catch {
                            print("HealthKit Error: \(error)")
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "heart.text.square.fill")
                            .foregroundStyle(AppTheme.warmCoral)
                        Text("Authorize Apple Health")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(AppTheme.bodyText)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
            }
        }
        .cardStyle()
        .animation(.spring(response: 0.35), value: useMockData)
    }
    
    // MARK: - Data Section
    
    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "externaldrive.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.calmTeal)
                
                Text("STORED DATA")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.calmTeal)
                    .tracking(1.2)
                
                Spacer()
            }
            
            HStack {
                dataStatRow(icon: "waveform.path", label: "Readings", count: readingsCount)
                
                Rectangle()
                    .fill(AppTheme.subtleBorder)
                    .frame(width: 1, height: 40)
                
                dataStatRow(icon: "heart.text.clipboard", label: "Check-ins", count: checkinsCount)
            }
        }
        .cardStyle()
    }
    
    private func dataStatRow(icon: String, label: String, count: Int) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppTheme.secondaryText)
            
            Text("\(count)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.darkNavy)
            
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - About Section
    
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.goldenAmber)
                
                Text("ABOUT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.goldenAmber)
                    .tracking(1.2)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("RestCue")
                        .font(.headline)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Spacer()
                    
                    Text("v1.0.0")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(AppTheme.iconCircleBg)
                        )
                }
                
                Text("A predictive early-warning system that helps anxiety patients understand and manage panic attacks using real-time wearable biometric data, cognitive reattribution, and guided breathing exercises.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle()
    }
    
    // MARK: - Data Loading
    
    private func loadDataCounts() async {
        if useMockData {
            readingsCount = MockDataService.generateMockReadings().count
            checkinsCount = MockDataService.generateMockCheckins().count
        } else {
            do {
                let checkins = try await FirebaseManager.shared.fetchAllCheckins()
                checkinsCount = checkins.count
                
                let readings = try await FirebaseManager.shared.fetchRecentReadings(hours: 24 * 7)
                readingsCount = readings.count
            } catch {
                readingsCount = 0
                checkinsCount = 0
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(PreferencesManager.shared)
}
