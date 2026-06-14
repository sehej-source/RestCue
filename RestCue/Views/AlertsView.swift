//
//  AlertsView.swift
//  RestCue
//
//  Displays recent alerts. Filters out minor concerns for the child to prevent anxiety.
//

import SwiftUI

struct AlertsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PreferencesManager.self) private var prefs
    
    // We expect the parent view to inject the active alerts.
    var alerts: [AlertMessage]
    
    /// Filters the alerts based on the user's role.
    var filteredAlerts: [AlertMessage] {
        if prefs.appRole == .child {
            // Child: Hide "concern" alerts to prevent anxiety. Show only critical or safe.
            return alerts.filter { $0.severity != .concern }
        } else {
            // Parent: See everything.
            return alerts
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                
                if filteredAlerts.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(AppTheme.calmTeal)
                        
                        Text("You are good!")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(AppTheme.darkNavy)
                        
                        Text("No recent alerts. Everything is stable.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(filteredAlerts.sorted(by: { $0.date > $1.date })) { alert in
                                alertCard(for: alert)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Alerts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Alert Card
    
    @ViewBuilder
    private func alertCard(for alert: AlertMessage) -> some View {
        HStack(spacing: 16) {
            Circle()
                .fill(iconColor(for: alert.severity).opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: iconName(for: alert.severity))
                        .foregroundStyle(iconColor(for: alert.severity))
                )
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(alert.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Spacer()
                    
                    Text(alert.date, style: .time)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                
                // If it's a child, show the anxiety-reducing message.
                // If parent, show the raw technical message.
                Text(prefs.appRole == .child ? alert.childFacingMessage : alert.message)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(nil)
                
                if prefs.appRole == .child && alert.severity == .critical {
                    // Actionable suggestion
                    Button {
                        dismiss()
                        // In a real flow, this could trigger an environment value to open BreathingToolView
                    } label: {
                        Text("Start Breathing Exercise")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppTheme.warmCoral)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    private func iconColor(for severity: AlertSeverity) -> Color {
        switch severity {
        case .safe: return AppTheme.calmTeal
        case .concern: return AppTheme.goldenAmber
        case .critical: return AppTheme.warmCoral
        }
    }
    
    private func iconName(for severity: AlertSeverity) -> String {
        switch severity {
        case .safe: return "checkmark.shield.fill"
        case .concern: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        }
    }
}
