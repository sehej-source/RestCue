//
//  AlertMessage.swift
//  RestCue
//
//  Model representing a system or biometric alert.
//

import Foundation

enum AlertSeverity: String, Codable {
    /// Everything is fine.
    case safe = "Safe"
    /// A minor deviation. Suppressed for the child, shown to the parent.
    case concern = "Concern"
    /// A major deviation. Shown to both child and parent, triggers actionable advice.
    case critical = "Critical"
}

struct AlertMessage: Identifiable, Codable {
    var id = UUID()
    var date: Date
    var title: String
    var message: String
    var severity: AlertSeverity
    
    /// User-friendly, anxiety-reducing formatted message for the child UI.
    var childFacingMessage: String {
        switch severity {
        case .safe:
            return "You are doing great! Your vitals are completely stable."
        case .concern:
            // This theoretically shouldn't be shown to the child per rules, but just in case:
            return "Just keeping an eye on things. You are safe."
        case .critical:
            return "Your vitals show some stress. Let's do a quick breathing exercise together to recenter."
        }
    }
}
