//
//  UserCheckin.swift
//  RestCue
//
//  Data model for daily user anxiety check-ins stored in Firestore.
//

import Foundation
import FirebaseFirestore

// MARK: - UserCheckin Model

/// Represents a daily anxiety self-assessment check-in from the user.
/// Each check-in records the date and an anxiety severity score (1-10 scale).
/// These scores are paired with environmental data for correlation analysis.
struct UserCheckin: Identifiable, Codable {
    @DocumentID var id: String?
    var checkinDate: String     // "YYYY-MM-DD"
    var anxietyScore: Int       // 1-10
    var timestamp: Int          // Unix timestamp of entry
    var deviceId: String?       // Associated device ID
    
    // MARK: - Computed Properties
    
    /// Converts the Unix timestamp to a Swift `Date` object.
    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp))
    }
    
    // MARK: - Firestore Coding Keys
    
    /// Maps Swift property names to Firestore document field names.
    enum CodingKeys: String, CodingKey {
        case id
        case checkinDate = "checkin_date"
        case anxietyScore = "anxiety_score"
        case timestamp
        case deviceId = "device_id"
    }
}
