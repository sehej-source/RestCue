//
//  RoleSelectionView.swift
//  RestCue
//
//  First launch onboarding screen to determine if this device
//  belongs to the patient (Child) or the caregiver (Parent).
//

import SwiftUI

struct RoleSelectionView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()
                
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                VStack(spacing: 8) {
                    Text("Welcome to RestCue")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text("To get started, please tell us how you'll be using this app.")
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Spacer()
                
                VStack(spacing: 16) {
                    // Child / Patient Option
                    Button {
                        withAnimation {
                            prefs.appRole = .child
                        }
                    } label: {
                        HStack(spacing: 16) {
                            IconCircle(systemName: "person.fill", color: .white, size: 40)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("I am the patient")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("I want to monitor my own sleep and anxiety.")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.white)
                        }
                        .padding()
                        .background(AppTheme.primaryGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: AppTheme.primaryBlue.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    
                    // Parent / Caregiver Option
                    NavigationLink {
                        ParentLinkView()
                    } label: {
                        HStack(spacing: 16) {
                            IconCircle(systemName: "person.2.fill", color: AppTheme.calmTeal, size: 40)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("I am a caregiver")
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.darkNavy)
                                Text("I want to monitor my child's or patient's data.")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondaryText)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                    }
                }
                
                Spacer()
            }
            .padding(AppTheme.screenPadding)
            .background(AppTheme.background.ignoresSafeArea())
        }
    }
}

#Preview {
    RoleSelectionView()
        .environment(PreferencesManager.shared)
}
