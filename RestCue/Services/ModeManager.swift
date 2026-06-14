//
//  ModeManager.swift
//  RestCue
//
//  Context Engine that determines the active app mode (Daily Wear vs. Sleep Mode)
//  using location, time of day, and user preferences.
//

import SwiftUI
import CoreLocation
import Intents

enum AppMonitoringMode: String {
    case dailyWear = "Daily Wear Mode"
    case sleep = "Sleep Mode"
}

@Observable
final class ModeManager: NSObject, CLLocationManagerDelegate {
    
    // MARK: - Singleton
    
    static let shared = ModeManager()
    
    // MARK: - Properties
    
    /// The currently active monitoring mode determined by the Context Engine.
    private(set) var currentMode: AppMonitoringMode = .dailyWear
    
    /// Tracks if we are currently within the sleep window (e.g., 10 PM to 6 AM).
    private(set) var isSleepTime: Bool = false
    
    /// Tracks if we are physically at our "home" location (mocked/simulated for now).
    private(set) var isAtHome: Bool = true 
    
    /// Tracks if an iOS Focus Mode (like Do Not Disturb or Sleep) is active.
    private(set) var isFocusActive: Bool = false
    
    // CoreLocation
    private let locationManager = CLLocationManager()
    
    // MARK: - Initialization
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        
        // Start the engine
        evaluateContext()
        
        // Setup timer to evaluate time periodically
        Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            self?.evaluateContext()
        }
        
        // Check Focus Mode status
        checkFocusStatus()
    }
    
    // MARK: - Context Evaluation
    
    /// Re-evaluates all contextual factors and determines the active mode.
    func evaluateContext() {
        let prefs = PreferencesManager.shared
        
        // 1. User Override Check
        if prefs.forceSleepMode {
            currentMode = .sleep
            return
        }
        
        // 2. Smart Context Check
        guard prefs.useSmartContext else {
            currentMode = .dailyWear
            return
        }
        
        // 3. Evaluate Time (Assume Sleep Window: 10 PM - 6 AM)
        let hour = Calendar.current.component(.hour, from: Date())
        isSleepTime = (hour >= 22 || hour < 6)
        
        // 4. Mode Logic: If it's Sleep Time AND we are at home, or if Focus mode is active
        if (isSleepTime && isAtHome) || isFocusActive {
            currentMode = .sleep
        } else {
            currentMode = .dailyWear
        }
    }
    
    // MARK: - Focus Mode Integration
    
    private func checkFocusStatus() {
        // Only works if app has Focus Status entitlement, but we check safely.
        if #available(iOS 15.0, *) {
            INFocusStatusCenter.default.requestAuthorization { [weak self] status in
                if status == .authorized {
                    let focusStatus = INFocusStatusCenter.default.focusStatus
                    DispatchQueue.main.async {
                        self?.isFocusActive = focusStatus.isFocused ?? false
                        self?.evaluateContext()
                    }
                }
            }
        }
    }
    
    // MARK: - Location Delegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // In a full implementation, we'd compare location to a saved Home coordinate.
        // For this Context Engine, we simulate being at home.
        isAtHome = true
        evaluateContext()
    }
}
