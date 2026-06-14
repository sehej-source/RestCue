//
//  ScreenTimeManager.swift
//  RestCue
//
//  Manages FamilyControls authorization and handles saving/loading
//  the user's selected FamilyActivitySelection for digital wellbeing.
//

import Foundation
import FamilyControls
import SwiftUI

@Observable
final class ScreenTimeManager {
    static let shared = ScreenTimeManager()
    
    var isAuthorized: Bool = false
    
    // The selection of apps the user wishes to monitor
    var activitySelection: FamilyActivitySelection {
        didSet {
            saveSelection()
        }
    }
    
    private let prefs = PreferencesManager.shared
    
    private init() {
        self.activitySelection = FamilyActivitySelection()
        loadSelection()
    }
    
    /// Requests Family Controls authorization from the OS.
    @MainActor
    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            self.isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
            
            // If authorized, flip the toggle in preferences automatically
            if self.isAuthorized {
                prefs.screenTimeEnabled = true
            }
            
            print("Family Controls Authorization: \(self.isAuthorized ? "Approved" : "Denied/Pending")")
        } catch {
            print("Failed to request Family Controls authorization: \(error)")
            self.isAuthorized = false
            prefs.screenTimeEnabled = false
        }
    }
    
    /// Saves the current FamilyActivitySelection to PreferencesManager as JSON data.
    private func saveSelection() {
        do {
            let data = try JSONEncoder().encode(activitySelection)
            prefs.familyActivitySelectionRaw = data
        } catch {
            print("Error encoding FamilyActivitySelection: \(error)")
        }
    }
    
    /// Loads the saved FamilyActivitySelection from PreferencesManager.
    private func loadSelection() {
        guard let data = prefs.familyActivitySelectionRaw else { return }
        do {
            let selection = try JSONDecoder().decode(FamilyActivitySelection.self, from: data)
            self.activitySelection = selection
        } catch {
            print("Error decoding FamilyActivitySelection: \(error)")
        }
    }
}
