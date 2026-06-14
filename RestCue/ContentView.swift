import SwiftUI

// MARK: - Tab Enum

enum AppTab: Int, CaseIterable {
    case home
    case chat
    case discover
    case insights
    case timeline
    
    var title: String {
        switch self {
        case .home: return "Home"
        case .chat: return "Chat"
        case .discover: return "Discover"
        case .insights: return "Insights"
        case .timeline: return "Timeline"
        }
    }
    
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .chat: return "sparkles.rectangle.stack.fill"
        case .discover: return "safari.fill"
        case .insights: return "chart.bar.fill"
        case .timeline: return "list.bullet.rectangle"
        }
    }
}

// MARK: - Content View

struct ContentView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    @State private var selectedTab: AppTab = .home
    @State private var showGrounding = false
    @State private var isKeyboardVisible = false
    @Namespace private var animationNamespace
    
    var body: some View {
        Group {
            if prefs.appRole == .unassigned {
                RoleSelectionView()
            } else if !prefs.isLoggedIn {
                SignInView()
            } else {
                switch prefs.appRole {
                case .unassigned:
                    RoleSelectionView()
                case .child:
                    childContentView
                case .parent:
                    ParentContentView()
                }
            }
        }
        .preferredColorScheme(prefs.forceSleepMode ? .dark : .light)
    }
    
    private var childContentView: some View {
        ZStack {
            // Main Content
            TabView(selection: $selectedTab) {
                NavigationStack {
                    HomeView(showGrounding: $showGrounding)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.home)
                
                NavigationStack {
                    ChatbotView(selectedTab: $selectedTab)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.chat)
                
                NavigationStack {
                    DiscoverView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.discover)
                
                NavigationStack {
                    InsightsView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.insights)
                
                NavigationStack {
                    TimelineView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(AppTab.timeline)
            }
            .toolbar(.hidden, for: .tabBar)
            .safeAreaInset(edge: .bottom) {
                if !isKeyboardVisible {
                    Color.clear.frame(height: 90)
                }
            }
            
            // Custom Tab Bar Overlay
            if !isKeyboardVisible {
                VStack {
                    Spacer()
                    customTabBar
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isKeyboardVisible = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isKeyboardVisible = false
            }
        }
    }
    
    // MARK: - Custom Tab Bar
    
    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                tabButton(for: tab)
            }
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
    
    private func tabButton(for tab: AppTab) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: .semibold))
                
                Text(tab.title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(selectedTab == tab ? .white : .white.opacity(0.5))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                ZStack {
                    if selectedTab == tab {
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .matchedGeometryEffect(id: "TabIndicator", in: animationNamespace)
                    }
                }
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sign In View

struct SignInView: View {
    @Environment(PreferencesManager.self) private var prefs
    
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Logo or Icon
                ZStack {
                    Circle()
                        .fill(AppTheme.primaryBlue.opacity(0.1))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "lungs.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(AppTheme.primaryGradient)
                }
                
                VStack(spacing: 8) {
                    Text("Welcome to RestCue")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text("Your personalized AI mental health companion and monitoring platform.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                
                Spacer()
                
                // Google Sign In Button
                Button {
                    // For now, this is a mocked UI gateway.
                    // A real implementation would call GoogleSignIn SDK here
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        prefs.isLoggedIn = true
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "g.circle.fill")
                            .font(.title2)
                        Text("Continue with Google")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.cardWhite)
                    .foregroundStyle(AppTheme.darkNavy)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(AppTheme.subtleBorder, lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 50)
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(PreferencesManager.shared)
}
