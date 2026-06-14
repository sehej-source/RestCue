//
//  ParentContentView.swift
//  RestCue
//
//  The main tab-bar layout for the Caregiver / Parent mode.
//

import SwiftUI

struct ParentContentView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    ParentDashboardView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(0)
                
                NavigationStack {
                    InsightsView() // Reuses existing Insights (it will query targetDeviceId)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(1)
                
                NavigationStack {
                    TimelineView() // Reuses existing Timeline
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(2)
                
                NavigationStack {
                    SettingsView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(3)
            }
            .toolbar(.hidden, for: .tabBar)
            
            // Custom Tab Bar Overlay
            VStack {
                Spacer()
                parentTabBar
            }
        }
    }
    
    private var parentTabBar: some View {
        HStack(spacing: 0) {
            tabButton(title: "Dashboard", icon: "shield.fill", index: 0)
            tabButton(title: "Insights", icon: "chart.bar.fill", index: 1)
            tabButton(title: "Timeline", icon: "list.bullet.rectangle", index: 2)
            tabButton(title: "Settings", icon: "gearshape.fill", index: 3)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(AppTheme.darkNavy)
                .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 8)
        )
        .padding(.horizontal, 40)
        .padding(.bottom, 6)
    }
    
    private func tabButton(title: String, icon: String, index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                selectedTab = index
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(selectedTab == index ? AppTheme.calmTeal : .white.opacity(0.5))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                selectedTab == index
                    ? Capsule().fill(AppTheme.calmTeal.opacity(0.15))
                    : nil
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ParentContentView()
        .environment(PreferencesManager.shared)
}
