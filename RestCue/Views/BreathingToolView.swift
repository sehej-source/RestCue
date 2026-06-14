//
//  BreathingToolView.swift
//  RestCue
//
//  A full-screen presentation of the BreathingCircle tool.
//

import SwiftUI

struct BreathingToolView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
            }
            .padding()
            
            Spacer()
            
            Text("Box Breathing")
                .font(.title.bold())
                .foregroundStyle(AppTheme.darkNavy)
                .padding(.bottom, 8)
            
            Text("Follow the circle to regulate your nervous system.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            
            BreathingCircle()
            
            Spacer()
            Spacer()
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }
}

#Preview {
    BreathingToolView()
}
