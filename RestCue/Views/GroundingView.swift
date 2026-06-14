//
//  GroundingView.swift
//  RestCue
//
//  The grounding & reattribution screen — shown during a panic event.
//  Presents the reality-check message, actionable steps, a breathing exercise,
//  and an anxiety self-assessment slider with check-in submission.
//

import SwiftUI

// MARK: - GroundingView

struct GroundingView: View {
    
    /// The grounding message from the GroundingEngine.
    var groundingMessage: String = "Take a deep breath. You are safe. Let's focus on your breathing right now."
    
    /// Whether to use mock data, persisted across launches.
    @AppStorage("useMockData") private var useMockData = false
    
    /// ViewModel for the grounding session.
    @State private var viewModel: GroundingViewModel?
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.sectionSpacing) {
                // 1. Reality Check Card
                RealityCheckCard(message: currentViewModel.groundingMessage)
                
                // 2. Action Checklist
                ActionChecklist(
                    items: currentViewModel.actionItems,
                    checkedItems: Binding(
                        get: { currentViewModel.checkedItems },
                        set: { currentViewModel.checkedItems = $0 }
                    )
                )
                
                // 3. Breathing Circle Card
                breathingCard
                
                // 4. Anxiety Score Card
                anxietyScoreCard
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Your Space")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if viewModel == nil {
                viewModel = GroundingViewModel(
                    groundingMessage: groundingMessage,
                    useMockData: useMockData
                )
            }
        }
    }
    
    /// The current (or fallback) view model.
    private var currentViewModel: GroundingViewModel {
        viewModel ?? GroundingViewModel(groundingMessage: groundingMessage, useMockData: useMockData)
    }
    
    // MARK: - Breathing Card
    
    private var breathingCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "lungs.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.calmTeal)
                
                Text("GUIDED BREATHING")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.calmTeal)
                    .tracking(1.2)
                
                Spacer()
            }
            
            BreathingCircle()
                .padding(.vertical, 12)
        }
        .cardStyle()
    }
    
    // MARK: - Anxiety Score Card
    
    private var anxietyScoreCard: some View {
        VStack(spacing: 18) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("SELF-ASSESSMENT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
            }
            
            if currentViewModel.hasSubmitted {
                // Gentle confirmation
                submittedConfirmation
            } else {
                // Question + Slider + Submit
                Text("How anxious do you feel?")
                    .font(.headline)
                    .foregroundStyle(AppTheme.darkNavy)
                
                // Large score display
                Text("\(Int(currentViewModel.anxietyScore))")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(scoreColor)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3), value: Int(currentViewModel.anxietyScore))
                
                // Slider
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { currentViewModel.anxietyScore },
                            set: { currentViewModel.anxietyScore = $0 }
                        ),
                        in: 1...10,
                        step: 1
                    )
                    .tint(scoreColor)
                    
                    // Min/Max labels
                    HStack {
                        Text("1 — Calm")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                        
                        Spacer()
                        
                        Text("10 — Severe")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                
                // Submit button
                Button {
                    Task {
                        await currentViewModel.submitCheckin()
                    }
                } label: {
                    HStack(spacing: 8) {
                        if currentViewModel.isSubmitting {
                            ProgressView()
                                .tint(.white)
                        }
                        
                        Text("Save Check-in")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppTheme.primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(currentViewModel.isSubmitting)
            }
        }
        .cardStyle()
    }
    
    // MARK: - Submitted Confirmation
    
    private var submittedConfirmation: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.softGreen.opacity(0.12))
                    .frame(width: 56, height: 56)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(AppTheme.softGreen)
            }
            
            Text("Check-in saved")
                .font(.headline)
                .foregroundStyle(AppTheme.darkNavy)
            
            Text("You're doing great. Take all the time you need.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 8)
        .transition(.scale.combined(with: .opacity))
    }
    
    // MARK: - Score Color
    
    /// Maps the anxiety score to a color gradient from teal (calm) to coral (severe).
    private var scoreColor: Color {
        let score = Int(currentViewModel.anxietyScore)
        switch score {
        case 1...3: return AppTheme.calmTeal
        case 4...6: return AppTheme.goldenAmber
        case 7...10: return AppTheme.warmCoral
        default: return AppTheme.primaryBlue
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        GroundingView(
            groundingMessage: "Take a deep breath. Your room temperature rose by 4.2°F while you slept, making the air feel warm. Your body is reacting normally."
        )
    }
}
