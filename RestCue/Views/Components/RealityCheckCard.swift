//
//  RealityCheckCard.swift
//  RestCue
//
//  Displays the contextual grounding message from the GroundingEngine
//  in a calm, high-readability card with a teal left accent border.
//

import SwiftUI

// MARK: - RealityCheckCard

struct RealityCheckCard: View {
    
    /// The contextual grounding / reality-check message to display.
    let message: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header — "Reality Check" label with shield icon
            HStack(spacing: 8) {
                Image(systemName: "shield.checkered")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.calmTeal)
                
                Text("REALITY CHECK")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.calmTeal)
                    .tracking(1.2)
            }
            
            // Grounding message body — optimized for readability during panic
            Text(message)
                .font(.body)
                .foregroundStyle(AppTheme.bodyText)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle()
        .overlay(alignment: .leading) {
            // Teal left accent border
            RoundedRectangle(cornerRadius: 2)
                .fill(AppTheme.calmTeal)
                .frame(width: 4)
                .padding(.vertical, 8)
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppTheme.background.ignoresSafeArea()
        
        RealityCheckCard(
            message: "Take a deep breath. Your room temperature rose by 4.2°F while you slept, making the air feel warm and stuffy. Your body is reacting normally to this change — it is not an emergency."
        )
        .padding(.horizontal, AppTheme.screenPadding)
    }
}
