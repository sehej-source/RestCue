import SwiftUI
import FirebaseCore

// MARK: - Firebase App Delegate

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let dict = NSDictionary(contentsOfFile: path),
           let apiKey = dict["API_KEY"] as? String,
           apiKey != "YOUR_API_KEY_HERE" {
            FirebaseApp.configure()
        } else {
            print("⚠️ Firebase SDK not initialized: GoogleService-Info.plist contains placeholder values.")
        }
        return true
    }
}

// MARK: - App Entry Point

@main
struct RestCueApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(PreferencesManager.shared)
        }
    }
}
