//
//  InterventionLog.swift
//  RestCue
//
//  Data model for logging clinical or lifestyle interventions.
//

import Foundation
import FirebaseFirestore

// MARK: - InterventionLog Model

/// Represents a specific intervention or change the user made (e.g., "Bought air purifier", "Started new medication").
/// Used in the Timeline view for Split-View Analysis to measure environmental/anxiety changes before and after the event.
struct InterventionLog: Identifiable, Codable {
    var id: String = UUID().uuidString
    var title: String
    var note: String?
    var timestamp: Int          // Unix timestamp of the intervention date
    var deviceId: String?       // Associated device ID
    
    // MARK: - Computed Properties
    
    /// Converts the Unix timestamp to a Swift `Date` object.
    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp))
    }
    
    // MARK: - Firestore Coding Keys
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case note
        case timestamp
        case deviceId = "device_id"
    }
}
