//
//  ParentDashboardView.swift
//  RestCue
//
//  The primary monitoring dashboard for the caregiver. Displays the child's
//  live anxiety status, their room's environmental conditions, and educational resources.
//

import SwiftUI
import FirebaseFirestore

struct ParentDashboardView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    @State private var latestReading: EnvironmentalLog?
    @State private var isAnxious: Bool = false
    @State private var isLoading: Bool = false
    @State private var listenerRegistration: ListenerRegistration?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.sectionSpacing) {
                    
                    // Header
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Patient Dashboard")
                            .font(.title2.bold())
                            .foregroundStyle(AppTheme.darkNavy)
                        
                        Text(Date().formattedFullDate)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
                    
                    // Live Status Card
                    liveStatusCard
                    
                    // Environment Card
                    environmentCard
                    
                    // Educational Resources Section
                    resourcesSection
                    
                }
                .padding(.horizontal, AppTheme.screenPadding)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .onAppear {
                setupLiveListener()
                Task { await loadLatestReading() }
            }
            .onDisappear {
                listenerRegistration?.remove()
            }
        }
    }
    
    // MARK: - Live Status Card
    
    private var liveStatusCard: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "heart.text.clipboard.fill")
                    .foregroundStyle(isAnxious ? AppTheme.warmCoral : AppTheme.softGreen)
                
                Text("CURRENT STATUS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isAnxious ? AppTheme.warmCoral : AppTheme.softGreen)
                    .tracking(1.0)
                
                Spacer()
                
                if isLoading {
                    ProgressView().scaleEffect(0.8)
                } else {
                    Text("Live")
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((isAnxious ? AppTheme.warmCoral : AppTheme.softGreen).opacity(0.1))
                        .clipShape(Capsule())
                }
            }
            
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill((isAnxious ? AppTheme.warmCoral : AppTheme.softGreen).opacity(0.15))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: isAnxious ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                        .font(.title)
                        .foregroundStyle(isAnxious ? AppTheme.warmCoral : AppTheme.softGreen)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(isAnxious ? "Experiencing Anxiety" : "Calm & Resting")
                        .font(.headline)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text(isAnxious ? "Your patient has initiated a grounding session." : "No panic events currently reported.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .lineLimit(2)
                }
                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isAnxious ? AppTheme.warmCoral.opacity(0.5) : AppTheme.subtleBorder.opacity(0.6), lineWidth: isAnxious ? 2 : 1)
                )
                .shadow(
                    color: (isAnxious ? AppTheme.warmCoral : Color.black).opacity(isAnxious ? 0.3 : 0.05),
                    radius: isAnxious ? 15 : 10,
                    x: 0,
                    y: isAnxious ? 8 : 4
                )
        )
        // Pulsing animation if anxious
        .animation(.easeInOut(duration: 1.0).repeatCount(isAnxious ? .max : 0, autoreverses: true), value: isAnxious)
    }
    
    // MARK: - Environment Card
    
    private var environmentCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "sensor")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("PATIENT ROOM")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.0)
                
                Spacer()
                
                if let syncDate = latestReading?.date {
                    Text(syncDate, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            
            HStack(spacing: 0) {
                statColumn(
                    icon: "thermometer.medium",
                    iconColor: AppTheme.warmCoral,
                    value: latestReading?.temperature.temperatureString ?? "--",
                    label: "Temp"
                )
                
                Rectangle()
                    .fill(AppTheme.subtleBorder)
                    .frame(width: 1, height: 60)
                
                statColumn(
                    icon: "humidity.fill",
                    iconColor: AppTheme.primaryBlue,
                    value: latestReading?.humidity.humidityString ?? "--",
                    label: "Humidity"
                )
                
                Rectangle()
                    .fill(AppTheme.subtleBorder)
                    .frame(width: 1, height: 60)
                
                statColumn(
                    icon: "wind",
                    iconColor: AppTheme.calmTeal,
                    value: latestReading?.gasResistance.airQualityLabel ?? "--",
                    label: "Air"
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
            
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Educational Resources Section
    
    private var resourcesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Educational Resources")
                .font(.headline)
                .foregroundStyle(AppTheme.darkNavy)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    NavigationLink {
                        CaregiverArticleView(
                            title: "De-escalation 101",
                            subtitle: "Supporting your child in the moment",
                            iconName: "hands.sparkles.fill",
                            iconColor: AppTheme.primaryBlue,
                            content: ArticleStore.deescalation
                        )
                    } label: {
                        ResourceCard(
                            title: "De-escalation",
                            subtitle: "How to help during an attack",
                            iconName: "hands.sparkles.fill",
                            iconColor: AppTheme.primaryBlue,
                            backgroundGradient: AppTheme.primaryGradient
                        ) {}
                        .allowsHitTesting(false) // Let the NavLink handle the tap
                    }
                    
                    NavigationLink {
                        CaregiverArticleView(
                            title: "Sleep Hygiene",
                            subtitle: "Building healthy habits",
                            iconName: "moon.stars.fill",
                            iconColor: AppTheme.goldenAmber,
                            content: ArticleStore.sleepHygiene
                        )
                    } label: {
                        ResourceCard(
                            title: "Sleep Hygiene",
                            subtitle: "Preventing night terrors",
                            iconName: "moon.stars.fill",
                            iconColor: AppTheme.goldenAmber,
                            backgroundGradient: LinearGradient(colors: [AppTheme.goldenAmber, Color(hex: "F4A261")], startPoint: .topLeading, endPoint: .bottomTrailing)
                        ) {}
                        .allowsHitTesting(false)
                    }
                    
                    NavigationLink {
                        CaregiverArticleView(
                            title: "Triggers",
                            subtitle: "Understanding environmental data",
                            iconName: "sensor",
                            iconColor: AppTheme.calmTeal,
                            content: ArticleStore.environmentalTriggers
                        )
                    } label: {
                        ResourceCard(
                            title: "Room Triggers",
                            subtitle: "Why the environment matters",
                            iconName: "sensor",
                            iconColor: AppTheme.calmTeal,
                            backgroundGradient: AppTheme.breathingGradient
                        ) {}
                        .allowsHitTesting(false)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 4) // accommodate shadows
            }
            .padding(.horizontal, -AppTheme.screenPadding)
            .padding(.leading, AppTheme.screenPadding)
        }
    }
    
    // MARK: - Data Fetching
    
    private func setupLiveListener() {
        guard let targetId = prefs.targetDeviceId else { return }
        listenerRegistration = FirebaseManager.shared.listenToLiveStatus(for: targetId) { anxious in
            withAnimation { self.isAnxious = anxious }
        }
    }
    
    private func loadLatestReading() async {
        isLoading = true
        if let reading = try? await FirebaseManager.shared.fetchLatestReading() {
            await MainActor.run { self.latestReading = reading }
        }
        isLoading = false
    }
}

#Preview {
    ParentDashboardView()
        .environment(PreferencesManager.shared)
}
