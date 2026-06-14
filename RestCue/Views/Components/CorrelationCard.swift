//
//  CorrelationCard.swift
//  RestCue
//
//  Displays a single environmental correlation metric (e.g., temperature vs. anxiety)
//  with the Pearson r-value, a color-coded strength badge, and an icon.
//

import SwiftUI

// MARK: - CorrelationCard

struct CorrelationCard: View {
    
    /// Card title (e.g., "Temperature").
    let title: String
    
    /// The Pearson r-value. Nil if insufficient data.
    let value: Double?
    
    /// SF Symbol name for the metric icon.
    let icon: String
    
    /// Accent color for the icon circle.
    let iconColor: Color
    
    var body: some View {
        VStack(spacing: 14) {
            // Icon + Title
            HStack(spacing: 10) {
                IconCircle(systemName: icon, color: iconColor, size: 36)
                
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.bodyText)
                
                Spacer()
            }
            
            if let r = value {
                // r-value display
                Text(formattedR(r))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.darkNavy)
                
                // Strength classification badge
                let classification = CorrelationEngine.classifyStrength(r)
                
                Text(classification.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(badgeTextColor(for: r))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(badgeBackgroundColor(for: r))
                    )
            } else {
                // Insufficient data state
                Text("—")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.secondaryText.opacity(0.4))
                
                Text("Insufficient Data")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .frame(minWidth: 140)
        .cardStyle()
    }
    
    // MARK: - Helpers
    
    /// Formats the r-value to 2 decimal places with an explicit sign.
    private func formattedR(_ r: Double) -> String {
        let sign = r >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", r))"
    }
    
    /// Returns the badge text color based on correlation strength.
    private func badgeTextColor(for r: Double) -> Color {
        let magnitude = abs(r)
        if magnitude > 0.7 {
            return AppTheme.warmCoral
        } else if magnitude > 0.4 {
            return Color(hex: "8B6914") // Darker amber for readability
        } else {
            return AppTheme.softGreen
        }
    }
    
    /// Returns the badge background color based on correlation strength.
    private func badgeBackgroundColor(for r: Double) -> Color {
        let magnitude = abs(r)
        if magnitude > 0.7 {
            return AppTheme.warmCoral.opacity(0.12)
        } else if magnitude > 0.4 {
            return AppTheme.goldenAmber.opacity(0.2)
        } else {
            return AppTheme.softGreen.opacity(0.12)
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppTheme.background.ignoresSafeArea()
        
        HStack(spacing: 12) {
            CorrelationCard(
                title: "Temperature",
                value: 0.72,
                icon: "thermometer.medium",
                iconColor: AppTheme.warmCoral
            )
            
            CorrelationCard(
                title: "Air Quality",
                value: nil,
                icon: "wind",
                iconColor: AppTheme.calmTeal
            )
        }
        .padding(.horizontal, AppTheme.screenPadding)
    }
}
