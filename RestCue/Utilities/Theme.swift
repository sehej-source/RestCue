import SwiftUI

// MARK: - Design System

enum AppTheme {
    
    // MARK: - Color Palette
    
    /// Main screen background — soft gray in light, near black in dark
    static let background = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? UIColor(white: 0.05, alpha: 1.0) : UIColor(hex: "F2F4F7")
    }))
    
    /// Card backgrounds — pure white in light, dark gray in dark
    static let cardWhite = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? UIColor(white: 0.12, alpha: 1.0) : .white
    }))
    
    /// Primary action color — buttons, active tabs, accents
    static let primaryBlue = Color(hex: "3B6CE4")
    
    /// Light blue — pill badges, selected state backgrounds
    static let lightBlue = Color(hex: "E8EEFB")
    
    /// Breathing circle, positive/good states
    static let calmTeal = Color(hex: "2A9D8F")
    
    /// Checkmarks, positive indicators
    static let softGreen = Color(hex: "4CAF7D")
    
    /// Strong correlation, alerts
    static let warmCoral = Color(hex: "E76F51")
    
    /// Moderate correlation
    static let goldenAmber = Color(hex: "E9C46A")
    
    /// Tab bar background, primary text
    static let darkNavy = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? UIColor(white: 0.18, alpha: 1.0) : UIColor(hex: "1A2438")
    }))
    
    /// Primary body text
    static let bodyText = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? .white : UIColor(hex: "2D3748")
    }))
    
    /// Secondary/muted text
    static let secondaryText = Color(hex: "8E99A4")
    
    /// Icon circle backgrounds
    static let iconCircleBg = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? UIColor(white: 0.2, alpha: 1.0) : UIColor(hex: "EDF0F7")
    }))
    
    /// Subtle border color
    static let subtleBorder = Color(uiColor: UIColor(dynamicProvider: { trait in
        trait.userInterfaceStyle == .dark ? UIColor(white: 0.3, alpha: 1.0) : UIColor(hex: "E2E8F0")
    }))
    
    // MARK: - Gradients
    
    static let breathingGradient = LinearGradient(
        colors: [calmTeal, Color(hex: "45B7AA")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let primaryGradient = LinearGradient(
        colors: [primaryBlue, Color(hex: "5B8DEF")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // MARK: - Card Styling
    
    static let cardCornerRadius: CGFloat = 20
    static let cardPadding: CGFloat = 20
    static let cardShadowColor = Color.black.opacity(0.05)
    static let cardShadowRadius: CGFloat = 16
    static let cardShadowY: CGFloat = 4
    
    // MARK: - Icon Circles
    
    static let iconCircleSize: CGFloat = 44
    static let iconSize: CGFloat = 20
    
    // MARK: - Spacing
    
    static let screenPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 20
    static let itemSpacing: CGFloat = 12
}

// MARK: - Card View Modifier

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(AppTheme.cardPadding)
            .background(AppTheme.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius)
                    .stroke(AppTheme.subtleBorder.opacity(0.6), lineWidth: 1)
            )
            .shadow(
                color: AppTheme.cardShadowColor,
                radius: AppTheme.cardShadowRadius,
                x: 0,
                y: AppTheme.cardShadowY
            )
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}

// MARK: - Icon Circle Component

struct IconCircle: View {
    let systemName: String
    var color: Color = AppTheme.primaryBlue
    var bgColor: Color = AppTheme.iconCircleBg
    var size: CGFloat = AppTheme.iconCircleSize
    
    var body: some View {
        ZStack {
            Circle()
                .fill(bgColor)
                .frame(width: size, height: size)
            
            Image(systemName: systemName)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(color)
        }
    }
}

// MARK: - Color Hex Extension

extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        
        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}

extension Color {
    init(hex: String) {
        self.init(uiColor: UIColor(hex: hex))
    }
}
