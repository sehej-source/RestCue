//
//  DiscoverView.swift
//  RestCue
//
//  A central hub for patients to find external resources like treatment centers
//  and educational articles about mental health.
//

import SwiftUI

struct DiscoverView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.sectionSpacing) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text("Discover")
                        .font(.title.bold())
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text("Resources to support your mental health journey.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .padding(.top, 16)
                
                // Map Navigation Card
                NavigationLink {
                    CentersMapView()
                } label: {
                    discoverCard(
                        title: "Find Nearby Centers",
                        subtitle: "Locate clinics, therapists, and mental health hospitals near you.",
                        iconName: "map.fill",
                        iconColor: AppTheme.primaryBlue,
                        gradient: AppTheme.primaryGradient
                    )
                }
                .buttonStyle(.plain)
                
                // Articles Navigation Card
                NavigationLink {
                    ArticlesListView()
                } label: {
                    discoverCard(
                        title: "Mental Health Library",
                        subtitle: "Read articles about managing anxiety, understanding triggers, and more.",
                        iconName: "book.pages.fill",
                        iconColor: AppTheme.calmTeal,
                        gradient: AppTheme.breathingGradient
                    )
                }
                .buttonStyle(.plain)
                
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.bottom, 100)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }
    
    private func discoverCard(title: String, subtitle: String, iconName: String, iconColor: Color, gradient: LinearGradient) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: iconName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(20)
        .background(gradient)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: iconColor.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
    }
}
