//
//  EnvironmentalLog.swift
//  RestCue
//
//  Data model for BME688 environmental sensor readings stored in Firestore.
//

import Foundation
import FirebaseFirestore

// MARK: - EnvironmentalLog Model

/// Represents a single environmental sensor reading from the ESP32/BME688 hardware module.
/// Each reading captures temperature, humidity, and gas resistance (air quality) at a specific timestamp.
struct EnvironmentalLog: Identifiable, Codable {
    @DocumentID var id: String?
    var timestamp: Int          // Unix timestamp
    var temperature: Double     // Fahrenheit
    var humidity: Double        // Relative humidity %
    var gasResistance: Double   // Raw sensor Ohms (higher = cleaner air)
    var bsecIaq: Double?        // BSEC Index of Air Quality (lower = better)
    var deviceId: String?
    
    // MARK: - Computed Properties
    
    /// Converts the Unix timestamp to a Swift `Date` object.
    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp))
    }
    
    // MARK: - Firestore Coding Keys
    
    /// Maps Swift property names to Firestore document field names.
    /// The ESP32 firmware uses abbreviated keys to minimize payload size.
    enum CodingKeys: String, CodingKey {
        case id
        case timestamp = "t"
        case temperature = "temp"
        case humidity = "hum"
        case gasResistance = "gas"
        case bsecIaq = "bsec_iaq"
        case deviceId = "device_id"
    }
}
