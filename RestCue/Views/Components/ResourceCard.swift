//
//  ResourceCard.swift
//  RestCue
//
//  A reusable card component for displaying educational resources or tools
//  in a horizontally scrolling list or grid.
//

import SwiftUI

struct ResourceCard: View {
    let title: String
    let subtitle: String
    let iconName: String
    let iconColor: Color
    var backgroundGradient: LinearGradient = AppTheme.primaryGradient
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.2))
                            .frame(width: 40, height: 40)
                        
                        Image(systemName: iconName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.7))
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(16)
            .frame(width: 160, height: 160)
            .background(backgroundGradient)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: iconColor.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    HStack {
        ResourceCard(
            title: "Guided Breathing",
            subtitle: "Calm your nervous system",
            iconName: "wind",
            iconColor: AppTheme.calmTeal,
            backgroundGradient: AppTheme.breathingGradient
        ) { }
        
        ResourceCard(
            title: "5-4-3-2-1",
            subtitle: "Grounding exercise",
            iconName: "hand.raised.fill",
            iconColor: AppTheme.primaryBlue,
            backgroundGradient: AppTheme.primaryGradient
        ) { }
    }
    .padding()
}
