//
//  PersonalizationView.swift
//  RestCue
//
//  An onboarding questionnaire that asks users about their triggers,
//  symptoms, and preferred grounding methods to tailor the AI Chatbot's responses.
//

import SwiftUI

struct PersonalizationView: View {
    @Environment(PreferencesManager.self) private var prefs
    @Environment(\.dismiss) private var dismiss
    
    @State private var step: Int = 1
    
    // Form Selections
    @State private var userName: String = ""
    @State private var triggers: Set<String> = []
    @State private var symptoms: Set<String> = []
    @State private var grounding: Set<String> = []
    @State private var medical: Set<String> = []
    
    let possibleTriggers = ["Work / School", "Social Situations", "Health Concerns", "Financial", "Unknown / Sudden"]
    let possibleSymptoms = ["Racing Heart", "Sweating / Heat Flashes", "Shortness of Breath", "Trembling", "Dizziness"]
    let possibleGrounding = ["Box Breathing", "5-4-3-2-1 Method", "Counting Backwards", "Physical Distraction", "Reassurance"]
    let possibleMedical = ["Asthma", "Heart Condition", "Sleep Apnea", "Chronic Migraines", "None"]
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                
                VStack(spacing: AppTheme.sectionSpacing) {
                    // Header
                    Text("Personalize Your AI")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.darkNavy)
                        .padding(.top)
                    
                    // Progress Indicator
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { index in
                            Capsule()
                                .fill(index <= step ? AppTheme.primaryBlue : AppTheme.subtleBorder)
                                .frame(height: 6)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, AppTheme.screenPadding)
                    
                    // Main Content
                    Spacer()
                    
                    Group {
                        if step == 1 {
                            nameInputStep()
                        } else if step == 2 {
                            selectionStep(
                                title: "What typically triggers your anxiety?",
                                options: possibleTriggers,
                                selections: $triggers
                            )
                        } else if step == 3 {
                            selectionStep(
                                title: "What physical symptoms do you feel most?",
                                options: possibleSymptoms,
                                selections: $symptoms
                            )
                        } else if step == 4 {
                            selectionStep(
                                title: "How do you prefer to be grounded?",
                                options: possibleGrounding,
                                selections: $grounding
                            )
                        } else if step == 5 {
                            selectionStep(
                                title: "Any existing medical conditions?",
                                options: possibleMedical,
                                selections: $medical
                            )
                        }
                    }
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: step)
                    
                    Spacer()
                    
                    // Bottom Navigation
                    Button {
                        if step < 5 {
                            step += 1
                        } else {
                            finishOnboarding()
                        }
                    } label: {
                        Text(step < 5 ? "Next" : "Finish")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.primaryGradient)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, AppTheme.screenPadding)
                    .padding(.bottom, 20)
                }
            }
        }
    }
    
    @ViewBuilder
    private func nameInputStep() -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("What's your name?")
                .font(.title3)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            
            TextField("Your name", text: $userName)
                .font(.body)
                .padding()
                .background(AppTheme.cardWhite)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.subtleBorder, lineWidth: 1)
                )
                .padding(.top, 20)
        }
        .cardStyle()
        .padding(.horizontal, AppTheme.screenPadding)
    }
    
    @ViewBuilder
    private func selectionStep(title: String, options: [String], selections: Binding<Set<String>>) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            
            Text("Select all that apply")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity)
            
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(options, id: \.self) { option in
                        Button {
                            if selections.wrappedValue.contains(option) {
                                selections.wrappedValue.remove(option)
                            } else {
                                selections.wrappedValue.insert(option)
                            }
                        } label: {
                            HStack {
                                Text(option)
                                    .font(.body)
                                    .foregroundStyle(selections.wrappedValue.contains(option) ? AppTheme.primaryBlue : AppTheme.darkNavy)
                                Spacer()
                                if selections.wrappedValue.contains(option) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.primaryBlue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(AppTheme.subtleBorder)
                                }
                            }
                            .padding()
                            .background(selections.wrappedValue.contains(option) ? AppTheme.primaryBlue.opacity(0.1) : AppTheme.cardWhite)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(selections.wrappedValue.contains(option) ? AppTheme.primaryBlue : AppTheme.subtleBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .cardStyle()
        .padding(.horizontal, AppTheme.screenPadding)
    }
    
    private func finishOnboarding() {
        prefs.userName = userName
        prefs.primaryTriggers = Array(triggers)
        prefs.physicalSymptoms = Array(symptoms)
        prefs.preferredGrounding = Array(grounding)
        prefs.medicalHistory = Array(medical)
        
        // Also capture a baseline HR and HRV for the watch integration
        // (In a real app, we'd query HealthKit here. For now, we set a default).
        prefs.saveBaseline(hrv: 65.0, heartRate: 65.0)
        
        dismiss()
    }
}

#Preview {
    PersonalizationView()
        .environment(PreferencesManager.shared)
}
