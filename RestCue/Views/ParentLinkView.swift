//
//  ParentLinkView.swift
//  RestCue
//
//  Allows a caregiver to enter the pairing code from their child's device
//  to securely subscribe to their data.
//

import SwiftUI

struct ParentLinkView: View {
    @Environment(PreferencesManager.self) private var prefs
    @State private var linkCode: String = ""
    @State private var isLinking = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 24) {
            IconCircle(systemName: "link.badge.plus", color: AppTheme.calmTeal, size: 80)
            
            Text("Link to Patient")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.darkNavy)
            
            Text("Enter the 6-digit pairing code shown on your child's or patient's device.")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            TextField("000000", text: $linkCode)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .padding()
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                .padding(.horizontal, 40)
            
            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(AppTheme.warmCoral)
            }
            
            Button {
                linkAccount()
            } label: {
                HStack {
                    if isLinking {
                        ProgressView().tint(.white)
                    } else {
                        Text("Connect")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.primaryBlue)
                .clipShape(Capsule())
            }
            .disabled(linkCode.count < 6 || isLinking)
            .padding(.top, 20)
            .padding(.horizontal, AppTheme.screenPadding)
            
            Spacer()
        }
        .padding(.top, 40)
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func linkAccount() {
        isLinking = true
        errorMessage = nil
        
        Task {
            // Check Firebase to ensure this code exists
            do {
                let isValid = try await FirebaseManager.shared.verifyParentLinkCode(linkCode)
                
                await MainActor.run {
                    if isValid {
                        prefs.targetDeviceId = linkCode
                        withAnimation {
                            prefs.appRole = .parent
                        }
                    } else {
                        errorMessage = "Invalid or expired code. Please try again."
                        isLinking = false
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Network error. Please try again."
                    isLinking = false
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ParentLinkView()
    }
    .environment(PreferencesManager.shared)
}
