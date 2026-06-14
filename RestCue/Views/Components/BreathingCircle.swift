//
//  BreathingCircle.swift
//  RestCue
//
//  A 4-phase guided breathing animation using PhaseAnimator (iOS 17+).
//  Guides the user through a box-breathing pattern: inhale → hold → exhale → hold.
//

import SwiftUI

// MARK: - Breathing Phase

/// The four phases of the box-breathing cycle.
/// Each phase lasts 4 seconds for a 16-second total cycle.
enum BreathingPhase: CaseIterable {
    case inhale
    case holdIn
    case exhale
    case holdOut
    
    /// The scale of the breathing circle during this phase.
    var circleScale: CGFloat {
        switch self {
        case .inhale:  return 1.0
        case .holdIn:  return 1.0
        case .exhale:  return 0.5
        case .holdOut: return 0.5
        }
    }
    
    /// The opacity of the breathing circle during this phase.
    var circleOpacity: Double {
        switch self {
        case .inhale:  return 1.0
        case .holdIn:  return 0.85
        case .exhale:  return 0.6
        case .holdOut: return 0.7
        }
    }
    
    /// The user-facing instruction label for this phase.
    var label: String {
        switch self {
        case .inhale:  return "Inhale..."
        case .holdIn:  return "Hold..."
        case .exhale:  return "Exhale..."
        case .holdOut: return "Hold..."
        }
    }
    
    /// Duration of this phase in seconds.
    var duration: Double { 4.0 }
}

// MARK: - BreathingCircle View

struct BreathingCircle: View {
    
    /// Base diameter of the breathing circle.
    private let baseSize: CGFloat = 180
    
    var body: some View {
        PhaseAnimator(BreathingPhase.allCases) { phase in
            VStack(spacing: 24) {
                ZStack {
                    // Outer ring — scales with the breathing circle
                    Circle()
                        .stroke(
                            AppTheme.calmTeal.opacity(0.25),
                            lineWidth: 2
                        )
                        .frame(width: baseSize + 24, height: baseSize + 24)
                        .scaleEffect(phase.circleScale)
                    
                    // Inner breathing circle with gradient fill
                    Circle()
                        .fill(AppTheme.breathingGradient)
                        .frame(width: baseSize, height: baseSize)
                        .scaleEffect(phase.circleScale)
                        .opacity(phase.circleOpacity)
                    
                    // Soft glow behind the circle
                    Circle()
                        .fill(AppTheme.calmTeal.opacity(0.12))
                        .frame(width: baseSize + 50, height: baseSize + 50)
                        .scaleEffect(phase.circleScale)
                        .blur(radius: 20)
                }
                
                // Phase instruction label
                Text(phase.label)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(AppTheme.calmTeal)
                    .contentTransition(.numericText())
            }
        } animation: { phase in
                .easeInOut(duration: phase.duration)
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppTheme.background.ignoresSafeArea()
        BreathingCircle()
    }
}
