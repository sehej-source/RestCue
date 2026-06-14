//
//  PreferencesManager.swift
//  RestCue
//
//  Manages user-specific preferences and baseline calibration limits.
//

import SwiftUI

// MARK: - AppRole

/// Defines whether this instance of the app is operating in Patient (Child) or Caregiver (Parent) mode.
enum AppRole: String {
    case unassigned
    case child
    case parent
}

// MARK: - PreferencesManager

/// Singleton manager for accessing user preferences, specifically the personalized
/// baseline environmental thresholds used by the GroundingEngine.
@Observable
final class PreferencesManager {
    
    // MARK: - Singleton
    
    static let shared = PreferencesManager()
    
    // MARK: - UserDefaults Storage
    
    private let defaults = UserDefaults.standard
    
    // MARK: - Properties
    
    /// Tracks if the user has completed the Baseline Calibration Wizard.
    var hasCompletedCalibration: Bool {
        didSet { defaults.set(hasCompletedCalibration, forKey: "hasCompletedCalibration") }
    }
    
    /// Tracks if the user is authenticated.
    var isLoggedIn: Bool {
        didSet { defaults.set(isLoggedIn, forKey: "isLoggedIn") }
    }
    
    /// The user's selected app role (Child or Parent).
    var appRole: AppRole {
        didSet { defaults.set(appRole.rawValue, forKey: "appRole") }
    }
    
    /// The linked target device ID. For a parent, this is the child's device ID.
    var targetDeviceId: String? {
        didSet { defaults.set(targetDeviceId, forKey: "targetDeviceId") }
    }
    
    /// The user's personalized baseline HRV (ms). Drops below this trigger alerts.
    var baselineHRV: Double {
        didSet { defaults.set(baselineHRV, forKey: "baselineHRV") }
    }
    
    /// The user's personalized baseline Heart Rate (bpm). Rises above this trigger alerts.
    var baselineHeartRate: Double {
        didSet { defaults.set(baselineHeartRate, forKey: "baselineHeartRate") }
    }
    
    // MARK: - AI Personalization Data
    
    var userName: String {
        didSet { defaults.set(userName, forKey: "userName") }
    }
    
    var primaryTriggers: [String] {
        didSet { defaults.set(primaryTriggers, forKey: "primaryTriggers") }
    }
    
    var physicalSymptoms: [String] {
        didSet { defaults.set(physicalSymptoms, forKey: "physicalSymptoms") }
    }
    
    var preferredGrounding: [String] {
        didSet { defaults.set(preferredGrounding, forKey: "preferredGrounding") }
    }
    
    var medicalHistory: [String] {
        didSet { defaults.set(medicalHistory, forKey: "medicalHistory") }
    }
    
    // MARK: - Context Engine Settings
    
    var forceSleepMode: Bool {
        didSet { defaults.set(forceSleepMode, forKey: "forceSleepMode") }
    }
    
    var useSmartContext: Bool {
        didSet { defaults.set(useSmartContext, forKey: "useSmartContext") }
    }
    
    // MARK: - Integrations
    
    var appleWatchInsightsEnabled: Bool {
        didSet { defaults.set(appleWatchInsightsEnabled, forKey: "appleWatchInsightsEnabled") }
    }
    
    var screenTimeEnabled: Bool {
        didSet { defaults.set(screenTimeEnabled, forKey: "screenTimeEnabled") }
    }
    
    var calendarSyncEnabled: Bool {
        didSet { defaults.set(calendarSyncEnabled, forKey: "calendarSyncEnabled") }
    }
    
    var canvasSyncEnabled: Bool {
        didSet { defaults.set(canvasSyncEnabled, forKey: "canvasSyncEnabled") }
    }
    
    /// Stored FamilyActivitySelection encoded as JSON data
    var familyActivitySelectionRaw: Data? {
        didSet { defaults.set(familyActivitySelectionRaw, forKey: "familyActivitySelectionRaw") }
    }
    
    // MARK: - Initialization
    
    private init() {
        self.hasCompletedCalibration = defaults.bool(forKey: "hasCompletedCalibration")
        self.isLoggedIn = defaults.bool(forKey: "isLoggedIn")
        
        let roleString = defaults.string(forKey: "appRole") ?? AppRole.unassigned.rawValue
        self.appRole = AppRole(rawValue: roleString) ?? .unassigned
        
        self.targetDeviceId = defaults.string(forKey: "targetDeviceId")
        
        // Provide defaults if not set or load them
        let hrv = defaults.double(forKey: "baselineHRV")
        self.baselineHRV = hrv == 0 ? 65.0 : hrv
        
        let hr = defaults.double(forKey: "baselineHeartRate")
        self.baselineHeartRate = hr == 0 ? 65.0 : hr
        
        self.userName = defaults.string(forKey: "userName") ?? ""
        self.primaryTriggers = defaults.stringArray(forKey: "primaryTriggers") ?? []
        self.physicalSymptoms = defaults.stringArray(forKey: "physicalSymptoms") ?? []
        self.preferredGrounding = defaults.stringArray(forKey: "preferredGrounding") ?? []
        self.medicalHistory = defaults.stringArray(forKey: "medicalHistory") ?? []
        
        self.forceSleepMode = defaults.bool(forKey: "forceSleepMode")
        
        // Default smart context to true on first launch
        if defaults.object(forKey: "useSmartContext") == nil {
            self.useSmartContext = true
        } else {
            self.useSmartContext = defaults.bool(forKey: "useSmartContext")
        }
        
        // Default Apple Watch insights to true
        if defaults.object(forKey: "appleWatchInsightsEnabled") == nil {
            self.appleWatchInsightsEnabled = true
        } else {
            self.appleWatchInsightsEnabled = defaults.bool(forKey: "appleWatchInsightsEnabled")
        }
        
        self.screenTimeEnabled = defaults.bool(forKey: "screenTimeEnabled")
        self.calendarSyncEnabled = defaults.bool(forKey: "calendarSyncEnabled")
        self.canvasSyncEnabled = defaults.bool(forKey: "canvasSyncEnabled")
        self.familyActivitySelectionRaw = defaults.data(forKey: "familyActivitySelectionRaw")
    }
    
    // MARK: - Methods
    
    /// Saves the active baseline samples.
    func saveBaseline(hrv: Double, heartRate: Double) {
        self.baselineHRV = hrv
        self.baselineHeartRate = heartRate
        self.hasCompletedCalibration = true
    }
}


// MARK: - CalendarManager

import EventKit

@Observable
final class CalendarManager {
    static let shared = CalendarManager()
    
    private let eventStore = EKEventStore()
    var isAuthorized: Bool = false
    
    private init() {
        checkAuthorizationStatus()
    }
    
    private func checkAuthorizationStatus() {
        let status = EKEventStore.authorizationStatus(for: .event)
        self.isAuthorized = (status == .authorized || status == .fullAccess)
    }
    
    @MainActor
    func requestAccess() async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            self.isAuthorized = granted
            if granted {
                PreferencesManager.shared.calendarSyncEnabled = true
            }
            return granted
        } catch {
            print("Failed to request calendar access: \(error)")
            self.isAuthorized = false
            return false
        }
    }
    
    func fetchUpcomingStressors() -> [String] {
        guard isAuthorized else { return [] }
        
        let calendars = eventStore.calendars(for: .event)
        let startDate = Date()
        let endDate = Calendar.current.date(byAdding: .day, value: 14, to: startDate)!
        
        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: calendars)
        let events = eventStore.events(matching: predicate)
        
        let stressKeywords = ["exam", "midterm", "final", "test", "deadline", "project", "presentation", "paper"]
        
        var stressors: [String] = []
        for event in events {
            guard let title = event.title?.lowercased() else { continue }
            if stressKeywords.contains(where: { title.contains($0) }) {
                stressors.append(event.title ?? "")
            }
        }
        return stressors
    }
}

// MARK: - CanvasManager

@Observable
final class CanvasManager {
    static let shared = CanvasManager()
    
    var isAuthorized: Bool = false
    
    private init() {
        // Initialize authorization state from preferences
        self.isAuthorized = PreferencesManager.shared.canvasSyncEnabled
    }
    
    @MainActor
    func simulateAuthorization() async -> Bool {
        // Simulate network delay for OAuth
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        self.isAuthorized = true
        PreferencesManager.shared.canvasSyncEnabled = true
        return true
    }
    
    func fetchUpcomingAssignments() -> [String] {
        guard isAuthorized else { return [] }
        // Return simulated mock assignments
        return [
            "CS 341 Final Project due next Friday",
            "Psych 101 Midterm 2 in 4 days"
        ]
    }
}

