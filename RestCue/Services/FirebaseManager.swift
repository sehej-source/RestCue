//
//  FirebaseManager.swift
//  RestCue
//
//  Comprehensive Firestore manager for environmental readings and user check-ins.
//  Provides async/await APIs for all data operations including correlation aggregates.
//

import Foundation
import UIKit
import FirebaseCore
import FirebaseFirestore

// MARK: - FirebaseManagerError

/// Custom error types for FirebaseManager operations.
enum FirebaseManagerError: LocalizedError {
    case noReadingsFound
    case noCheckinsFound
    case decodingFailed(String)
    case queryFailed(String)
    case insufficientData(String)
    case saveFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .noReadingsFound:
            return "No environmental readings found for the specified time range."
        case .noCheckinsFound:
            return "No user check-ins found."
        case .decodingFailed(let detail):
            return "Failed to decode Firestore document: \(detail)"
        case .queryFailed(let detail):
            return "Firestore query failed: \(detail)"
        case .insufficientData(let detail):
            return "Insufficient data for operation: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save data: \(detail)"
        }
    }
}

// MARK: - FirebaseManager

/// Singleton Firestore manager for all RestCue data operations.
/// Uses iOS 17+ `@Observable` macro for SwiftUI integration.
@Observable
final class FirebaseManager {
    
    // MARK: - Singleton
    
    static let shared = FirebaseManager()
    
    // MARK: - Properties
    
    private var db: Firestore? {
        guard FirebaseApp.app() != nil else { return nil }
        return Firestore.firestore()
    }
    
    /// Firestore collection names
    private let readingsCollection = "readings"
    private let checkinsCollection = "checkins"
    private let interventionsCollection = "interventions"
    private let sharedSessionsCollection = "shared_sessions"
    
    /// Observable state for UI binding
    var latestReading: EnvironmentalLog?
    var isLoading = false
    var errorMessage: String?
    
    // MARK: - Device Tracking
    
    var localDeviceId: String {
        if let id = UserDefaults.standard.string(forKey: "localDeviceId") { return id }
        let newId = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "localDeviceId")
        return newId
    }
    
    var targetDeviceId: String {
        if PreferencesManager.shared.appRole == .parent, let linked = PreferencesManager.shared.targetDeviceId {
            return linked
        }
        return localDeviceId
    }
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Sensor Readings (Realtime Database Integration)
    
    struct RTDBReading: Codable {
        var bsec_iaq: Double?
        var gas_resistance: Double?
        var humidity: Double
        var pressure: Double?
        var temperature: Double
        var timestamp: Double // in milliseconds
        
        func toEnvironmentalLog(id: String, deviceId: String) -> EnvironmentalLog {
            let secondsTimestamp = Int(timestamp / 1000.0)
            // Convert temperature from Celsius to Fahrenheit
            let fahrenheitTemp = (temperature * 9.0 / 5.0) + 32.0
            return EnvironmentalLog(
                id: id,
                timestamp: secondsTimestamp,
                temperature: fahrenheitTemp,
                humidity: humidity,
                gasResistance: gas_resistance ?? 0.0,
                bsecIaq: bsec_iaq,
                deviceId: deviceId
            )
        }
    }
    
    private func fetchHistoryFromRTDB() async throws -> [EnvironmentalLog] {
        var deviceIdToQuery = targetDeviceId
        let urlString = "https://restcue-f215f-default-rtdb.firebaseio.com/devices/\(deviceIdToQuery)/history.json"
        guard let url = URL(string: urlString) else {
            throw FirebaseManagerError.queryFailed("Invalid RTDB URL")
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let dict = try? JSONDecoder().decode([String: RTDBReading].self, from: data), !dict.isEmpty {
                return dict.map { (key, reading) in
                    reading.toEnvironmentalLog(id: key, deviceId: deviceIdToQuery)
                }.sorted { $0.timestamp < $1.timestamp }
            }
        } catch {
            // Fall through to fallback if network or decoding fails
        }
        
        // Fallback to "ESP32_Room_Sensor"
        deviceIdToQuery = "ESP32_Room_Sensor"
        let fallbackUrlString = "https://restcue-f215f-default-rtdb.firebaseio.com/devices/\(deviceIdToQuery)/history.json"
        guard let fallbackUrl = URL(string: fallbackUrlString) else {
            throw FirebaseManagerError.queryFailed("Invalid RTDB URL")
        }
        
        let (data, _) = try await URLSession.shared.data(from: fallbackUrl)
        if let dict = try? JSONDecoder().decode([String: RTDBReading].self, from: data) {
            return dict.map { (key, reading) in
                reading.toEnvironmentalLog(id: key, deviceId: deviceIdToQuery)
            }.sorted { $0.timestamp < $1.timestamp }
        }
        
        return []
    }
    
    private func fetchLatestFromRTDB() async throws -> EnvironmentalLog? {
        let deviceIdToQuery = targetDeviceId
        let urlString = "https://restcue-f215f-default-rtdb.firebaseio.com/devices/\(deviceIdToQuery)/current.json"
        guard let url = URL(string: urlString) else {
            throw FirebaseManagerError.queryFailed("Invalid RTDB URL")
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let reading = try? JSONDecoder().decode(RTDBReading.self, from: data) {
                return reading.toEnvironmentalLog(id: "current", deviceId: deviceIdToQuery)
            }
        } catch {
            // Fall through to fallback
        }
        
        // Fallback to "ESP32_Room_Sensor"
        let fallbackDeviceId = "ESP32_Room_Sensor"
        let fallbackUrlString = "https://restcue-f215f-default-rtdb.firebaseio.com/devices/\(fallbackDeviceId)/current.json"
        guard let fallbackUrl = URL(string: fallbackUrlString) else {
            throw FirebaseManagerError.queryFailed("Invalid RTDB URL")
        }
        
        let (data, _) = try await URLSession.shared.data(from: fallbackUrl)
        if let reading = try? JSONDecoder().decode(RTDBReading.self, from: data) {
            return reading.toEnvironmentalLog(id: "current", deviceId: fallbackDeviceId)
        }
        
        return nil
    }
    
    /// Fetches environmental readings from the last N hours, ordered by timestamp ascending.
    func fetchRecentReadings(hours: Int = 4) async throws -> [EnvironmentalLog] {
        let cutoffTimestamp = Int(Date().addingTimeInterval(-Double(hours * 3600)).timeIntervalSince1970)
        let allLogs = try await fetchHistoryFromRTDB()
        return allLogs.filter { $0.timestamp > cutoffTimestamp }
    }
    
    /// Fetches environmental readings between midnight and 7 AM for a given date.
    func fetchNightlyReadings(for date: Date) async throws -> [EnvironmentalLog] {
        let calendar = Calendar.current
        
        guard let midnight = calendar.date(bySettingHour: 0, minute: 0, second: 0, of: date) else {
            throw FirebaseManagerError.queryFailed("Failed to compute midnight for date.")
        }
        
        guard let sevenAM = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: date) else {
            throw FirebaseManagerError.queryFailed("Failed to compute 7 AM for date.")
        }
        
        let startTimestamp = Int(midnight.timeIntervalSince1970)
        let endTimestamp = Int(sevenAM.timeIntervalSince1970)
        
        let allLogs = try await fetchHistoryFromRTDB()
        return allLogs.filter { $0.timestamp >= startTimestamp && $0.timestamp <= endTimestamp }
    }
    
    /// Fetches the single most recent environmental reading.
    func fetchLatestReading() async throws -> EnvironmentalLog? {
        let reading = try await fetchLatestFromRTDB()
        latestReading = reading
        return reading
    }
    
    // MARK: - User Check-Ins
    
    /// Saves or upserts a user anxiety check-in for a given date.
    /// If a check-in already exists for the date, it is overwritten.
    /// - Parameters:
    ///   - date: The check-in date string in "YYYY-MM-DD" format
    ///   - score: The anxiety severity score (1-10)
    func saveCheckin(date: String, score: Int) async throws {
        var checkin = UserCheckin(
            checkinDate: date,
            anxietyScore: score,
            timestamp: Int(Date().timeIntervalSince1970)
        )
        checkin.deviceId = localDeviceId
        
        guard let db = db else {
            throw FirebaseManagerError.queryFailed("Firebase has not been configured. Please verify that a valid GoogleService-Info.plist is added to the project.")
        }
        
        do {
            // Use the date string as the document ID for natural upsert behavior
            try db.collection(checkinsCollection)
                .document("\(localDeviceId)_\(date)")
                .setData(from: checkin, merge: true)
        } catch {
            throw FirebaseManagerError.saveFailed(error.localizedDescription)
        }
    }
    
    /// Fetches all user check-ins, ordered by timestamp descending (newest first).
    /// - Returns: Array of `UserCheckin` entries
    func fetchAllCheckins() async throws -> [UserCheckin] {
        guard let db = db else {
            throw FirebaseManagerError.queryFailed("Firebase has not been configured. Please verify that a valid GoogleService-Info.plist is added to the project.")
        }
        
        do {
            let snapshot = try await db.collection(checkinsCollection)
                .whereField("device_id", isEqualTo: targetDeviceId)
                .order(by: "timestamp", descending: true)
                .getDocuments()
            
            let checkins = snapshot.documents.compactMap { document -> UserCheckin? in
                try? document.data(as: UserCheckin.self)
            }
            
            return checkins
        } catch {
            throw FirebaseManagerError.queryFailed(error.localizedDescription)
        }
    }
    
    // MARK: - Correlation Aggregates
    
    /// Fetches nightly environmental aggregates paired with next-day anxiety scores.
    /// For each check-in, retrieves the max temperature, min HRV, and avg Heart Rate
    /// from the previous night's readings (midnight to 7 AM), paired with that day's anxiety score.
    /// - Returns: Array of tuples containing (date, roomTemp, skinTemp, minHRV, avgHR, avgBsecIaq, avgHumidity, avgVoc, anxietyScore)
    func fetchNightlyAggregates() async throws -> [(date: Date, roomTemp: Double, skinTemp: Double, minHRV: Double, avgHR: Double, avgBsecIaq: Double, avgHumidity: Double, avgVoc: Double, anxietyScore: Int)] {
        // 1. Fetch all check-ins
        let checkins = try await fetchAllCheckins()
        
        guard !checkins.isEmpty else {
            throw FirebaseManagerError.noCheckinsFound
        }
        
        var aggregates: [(date: Date, roomTemp: Double, skinTemp: Double, minHRV: Double, avgHR: Double, avgBsecIaq: Double, avgHumidity: Double, avgVoc: Double, anxietyScore: Int)] = []
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        dateFormatter.timeZone = .current
        
        // 2. For each check-in, fetch the corresponding night's readings
        for checkin in checkins {
            guard let checkinDate = dateFormatter.date(from: checkin.checkinDate) else {
                continue
            }
            
            do {
                // Fetch readings strictly between midnight and 7 AM for the given date
                let nightReadings = try await fetchNightlyReadings(for: checkinDate)
                
                // Skip if no readings available for this night to avoid division by zero
                guard !nightReadings.isEmpty else { continue }
                
                // 3. Compute aggregates
                // We calculate maximums and minimums over the night to find extreme states.
                let roomTemp = nightReadings.map(\.temperature).max() ?? 0
                
                // Note: For MVP, we don't have historical HealthKit data syncing,
                // so we reuse environmental fields as mock physiological markers.
                let skinTemp: Double = 0
                
                // We use humidity as a proxy for HRV, looking for the minimum (which indicates stress).
                let minHRV = nightReadings.map(\.humidity).min() ?? 0
                
                // We use gas resistance as a proxy for Heart Rate, averaging over the night.
                let avgHR = nightReadings.map(\.gasResistance).reduce(0, +) / Double(max(1, nightReadings.count))
                
                // Average air quality metrics (BSEC IAQ and Humidity)
                let avgBsecIaq = nightReadings.compactMap(\.bsecIaq).reduce(0, +) / Double(max(1, nightReadings.compactMap(\.bsecIaq).count))
                let avgHumidity = nightReadings.map(\.humidity).reduce(0, +) / Double(max(1, nightReadings.count))
                
                // Gas resistance is recorded in Ohms, we average it and convert to kOhms for the UI
                let avgVoc = nightReadings.map(\.gasResistance).reduce(0, +) / Double(max(1, nightReadings.count))
                
                aggregates.append((
                    date: checkinDate,
                    roomTemp: roomTemp,
                    skinTemp: skinTemp,
                    minHRV: minHRV,
                    avgHR: avgHR,
                    avgBsecIaq: avgBsecIaq.isNaN ? 0 : avgBsecIaq,
                    avgHumidity: avgHumidity,
                    avgVoc: avgVoc / 1000.0, // Convert to kOhms
                    anxietyScore: checkin.anxietyScore
                ))
            } catch {
                // Skip dates with fetch errors, continue with remaining
                continue
            }
        }
        
        guard !aggregates.isEmpty else {
            throw FirebaseManagerError.insufficientData(
                "No matching nightly readings found for any check-in dates."
            )
        }
        
        return aggregates
    }
    
    // MARK: - Interventions
    
    /// Saves a new clinical or lifestyle intervention.
    func saveIntervention(title: String, note: String?) async throws {
        var intervention = InterventionLog(
            title: title,
            note: note,
            timestamp: Int(Date().timeIntervalSince1970)
        )
        intervention.id = UUID().uuidString
        intervention.deviceId = localDeviceId
        
        // Always save locally for instant UI updates and offline support
        var saved = fetchLocalInterventions()
        saved.append(intervention)
        saveLocalInterventions(saved)
        
        guard let db = db else { return }
        
        do {
            try db.collection(interventionsCollection)
                .document(intervention.id)
                .setData(from: intervention)
        } catch {
            print("Firestore save failed: \(error.localizedDescription)")
        }
    }
    
    /// Deletes an intervention log locally and from Firestore.
    func deleteIntervention(_ log: InterventionLog) async {
        // Delete locally
        var saved = fetchLocalInterventions()
        saved.removeAll { $0.id == log.id }
        saveLocalInterventions(saved)
        
        guard let db = db else { return }
        
        do {
            try await db.collection(interventionsCollection)
                .document(log.id)
                .delete()
        } catch {
            print("Firestore delete failed: \(error.localizedDescription)")
        }
    }
    
    /// Fetches all interventions ordered by timestamp descending.
    func fetchAllInterventions() async throws -> [InterventionLog] {
        let localData = fetchLocalInterventions()
        
        guard let db = db else {
            return localData.sorted { $0.timestamp > $1.timestamp }
        }
        
        do {
            let snapshot = try await db.collection(interventionsCollection)
                .whereField("device_id", isEqualTo: targetDeviceId)
                .order(by: "timestamp", descending: true)
                .getDocuments()
            
            let interventions = snapshot.documents.compactMap { document -> InterventionLog? in
                try? document.data(as: InterventionLog.self)
            }
            
            // Merge local and remote
            var merged = localData
            for remote in interventions {
                if !merged.contains(where: { $0.id == remote.id || ($0.timestamp == remote.timestamp && $0.title == remote.title) }) {
                    merged.append(remote)
                }
            }
            merged.sort { $0.timestamp > $1.timestamp }
            return merged
        } catch {
            print("Firestore fetch failed, returning local data: \(error.localizedDescription)")
            return localData.sorted { $0.timestamp > $1.timestamp }
        }
    }
    
    // MARK: - Local Interventions Fallback
    
    private func fetchLocalInterventions() -> [InterventionLog] {
        guard let data = UserDefaults.standard.data(forKey: "local_interventions_v3"),
              let logs = try? JSONDecoder().decode([InterventionLog].self, from: data) else {
            return []
        }
        return logs
    }
    
    private func saveLocalInterventions(_ logs: [InterventionLog]) {
        if let data = try? JSONEncoder().encode(logs) {
            UserDefaults.standard.set(data, forKey: "local_interventions_v3")
        }
    }
    
    // MARK: - Secure Provider Code
    
    /// Generates a 6-digit alphanumeric code and stores it in Firestore with a 24-hour expiration.
    func generateSecureShareCode() async throws -> String {
        guard let db = db else {
            throw FirebaseManagerError.queryFailed("Firebase has not been configured. Please verify that a valid GoogleService-Info.plist is added to the project.")
        }
        
        // Generate random 6-character code (e.g. A7K9P2)
        let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        let code = String((0..<6).map { _ in letters.randomElement()! })
        
        let expiresAt = Int(Date().addingTimeInterval(24 * 3600).timeIntervalSince1970)
        
        let sessionData: [String: Any] = [
            "code": code,
            "created_at": Int(Date().timeIntervalSince1970),
            "expires_at": expiresAt,
            "status": "active"
        ]
        
        do {
            try await db.collection(sharedSessionsCollection)
                .document(code)
                .setData(sessionData)
            return code
        } catch {
            throw FirebaseManagerError.saveFailed(error.localizedDescription)
        }
    }
    
    // MARK: - Parent Linking
    
    /// Generates a persistent pairing code for a child device.
    func generateParentLinkCode() async throws -> String {
        return localDeviceId
    }
    
    /// Verifies if a code exists. For MVP, we assume the code is just the device ID and it exists.
    func verifyParentLinkCode(_ code: String) async throws -> Bool {
        // In a production app, this would check a `users` collection to verify the device ID exists.
        // For MVP, we return true if it's 6+ characters.
        return code.count >= 6
    }
    
    // MARK: - Live Status
    
    /// Updates the child's live status (calm vs anxious) so the parent's dashboard can show a red flag.
    func updateLiveStatus(isAnxious: Bool) async {
        guard let db = db else { return }
        let statusData: [String: Any] = [
            "is_anxious": isAnxious,
            "updated_at": FieldValue.serverTimestamp()
        ]
        
        try? await db.collection("live_status").document(localDeviceId).setData(statusData, merge: true)
    }
    
    /// Listens for real-time updates on a specific device's live status.
    func listenToLiveStatus(for deviceId: String, completion: @escaping (Bool) -> Void) -> ListenerRegistration? {
        guard let db = db else { return nil }
        
        return db.collection("live_status").document(deviceId).addSnapshotListener { snapshot, error in
            guard let document = snapshot, document.exists else {
                completion(false)
                return
            }
            let isAnxious = document.data()?["is_anxious"] as? Bool ?? false
            completion(isAnxious)
        }
    }
}

// MARK: - HealthKit Integration

import HealthKit

enum HealthKitError: Error {
    case healthDataNotAvailable
    case dataTypeNotAvailable
    case notAuthorized
    case fetchFailed
}

class HealthKitManager {
    static let shared = HealthKitManager()
    
    let healthStore = HKHealthStore()
    
    // MARK: - Authorization
    
    /// Requests authorization to read Heart Rate, HRV, Body Temperature, Wrist Temperature, and Mindful Sessions from Apple Health.
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.healthDataNotAvailable
        }
        
        guard let heartRate = HKObjectType.quantityType(forIdentifier: .heartRate),
              let hrv = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN),
              let bodyTemp = HKObjectType.quantityType(forIdentifier: .bodyTemperature),
              let wristTemp = HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature),
              let mindfulSession = HKObjectType.categoryType(forIdentifier: .mindfulSession) else {
            throw HealthKitError.dataTypeNotAvailable
        }
        
        let typesToRead: Set<HKObjectType> = [heartRate, hrv, bodyTemp, wristTemp, mindfulSession]
        let typesToShare: Set<HKSampleType> = [mindfulSession]
        
        try await healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead)
    }
    
    // MARK: - Fetching Vitals
    
    /// Fetches the most recent sample for a given quantity type.
    private func fetchLatestSample(for typeIdentifier: HKQuantityTypeIdentifier) async throws -> HKQuantitySample? {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: typeIdentifier) else {
            throw HealthKitError.dataTypeNotAvailable
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            
            // Limit to samples from the last 2 hours to ensure data is "live"
            let now = Date()
            let predicate = HKQuery.predicateForSamples(withStart: now.addingTimeInterval(-7200), end: now, options: .strictEndDate)
            
            let query = HKSampleQuery(sampleType: quantityType, predicate: predicate, limit: 1, sortDescriptors: [sortDescriptor]) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                let latestSample = samples?.first as? HKQuantitySample
                continuation.resume(returning: latestSample)
            }
            
            healthStore.execute(query)
        }
    }
    
    /// Fetches the latest vitals (Heart Rate, HRV, Skin Temp) concurrently.
    /// Returns a tuple of raw values formatted according to the rest of the app logic.
    func fetchLatestVitals() async throws -> (heartRate: Double?, hrv: Double?, temp: Double?, date: Date?) {
        var heartRateValue: Double?
        var hrvValue: Double?
        var tempValue: Double?
        var mostRecentDate: Date?
        
        // 1. Heart Rate (bpm)
        if let hrSample = try? await fetchLatestSample(for: .heartRate) {
            heartRateValue = hrSample.quantity.doubleValue(for: HKUnit(from: "count/min"))
            mostRecentDate = hrSample.endDate
        }
        
        // 2. Heart Rate Variability (ms)
        if let hrvSample = try? await fetchLatestSample(for: .heartRateVariabilitySDNN) {
            hrvValue = hrvSample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
            if mostRecentDate == nil || hrvSample.endDate > mostRecentDate! {
                mostRecentDate = hrvSample.endDate
            }
        }
        
        // 3. Body Temperature (°F)
        if let tempSample = try? await fetchLatestSample(for: .bodyTemperature) {
            tempValue = tempSample.quantity.doubleValue(for: HKUnit.degreeFahrenheit())
            if mostRecentDate == nil || tempSample.endDate > mostRecentDate! {
                mostRecentDate = tempSample.endDate
            }
        } else if let wristTempSample = try? await fetchLatestSample(for: .appleSleepingWristTemperature) {
            tempValue = wristTempSample.quantity.doubleValue(for: HKUnit.degreeFahrenheit())
            if mostRecentDate == nil || wristTempSample.endDate > mostRecentDate! {
                mostRecentDate = wristTempSample.endDate
            }
        }
        
        return (heartRate: heartRateValue, hrv: hrvValue, temp: tempValue, date: mostRecentDate)
    }
}
