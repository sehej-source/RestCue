//
//  CaregiverArticleView.swift
//  RestCue
//
//  A reading view for caregiver educational resources.
//

import SwiftUI

struct CaregiverArticleView: View {
    let title: String
    let subtitle: String
    let iconName: String
    let iconColor: Color
    let content: String
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 16) {
                    IconCircle(systemName: iconName, color: iconColor, size: 56)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.title2.bold())
                            .foregroundStyle(AppTheme.darkNavy)
                        
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .padding(.top, 16)
                
                Divider()
                
                // Content
                Text(content)
                    .font(.body)
                    .foregroundStyle(AppTheme.bodyText)
                    .lineSpacing(6)
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.bottom, 40)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Article Content Store

enum ArticleStore {
    static let deescalation = """
    When your child is experiencing a panic attack, their fight-or-flight system is fully activated. Rational thinking is often impaired during this time.
    
    1. Stay Calm Yourself: Your child will co-regulate with your nervous system. Speak in a slow, low, and calm voice.
    
    2. Validate, Don't Dismiss: Avoid saying "There's nothing to worry about." Instead say, "I see you're really scared right now. I'm right here with you."
    
    3. Encourage Grounding: Use the 5-4-3-2-1 method. Ask them to name 5 things they can see, 4 things they can touch, etc.
    
    4. Focus on Breathing: Don't just say "take a deep breath." Breathe with them. "Inhale on 4... Hold... Exhale on 4."
    """
    
    static let sleepHygiene = """
    Good sleep hygiene is critical for regulating anxiety and preventing night terrors.
    
    1. Consistent Schedule: Ensure your child goes to bed and wakes up at the exact same time every day, even on weekends.
    
    2. Room Environment: The ideal sleep temperature is between 65-68°F (18-20°C). RestCue monitors this for you.
    
    3. Wind Down Routine: Implement a 30-60 minute screen-free period before bed. Engage in calming activities like reading or a warm bath.
    
    4. Limit Stimulants: Avoid caffeine and high-sugar foods in the late afternoon and evening.
    """
    
    static let environmentalTriggers = """
    The physical environment plays a massive role in subconscious anxiety. 
    
    Air Quality: Poor ventilation can lead to stuffiness, which physically mimics the feeling of shortness of breath (a common panic symptom). Keep the room well-ventilated.
    
    Temperature: Spikes in body temperature often precede or accompany night terrors. Keeping the room cool prevents physiological distress.
    
    Humidity: Too high humidity makes the room feel oppressive, while too low can cause throat irritation, leading to waking up in a panic. Aim for 40-60%.
    """
}

#Preview {
    NavigationStack {
        CaregiverArticleView(
            title: "De-escalation 101",
            subtitle: "Supporting your child in the moment",
            iconName: "heart.text.clipboard.fill",
            iconColor: AppTheme.warmCoral,
            content: ArticleStore.deescalation
        )
    }
}
