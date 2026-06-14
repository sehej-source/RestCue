//
//  MockDataService.swift
//  RestCue
//
//  Mock data service for development and demo purposes.
//  Generates realistic wearable biometric sensor readings.
//

import Foundation

// MARK: - MockScenario

/// Predefined biometric scenarios for testing early warning algorithms.
enum MockScenario: String, CaseIterable, Identifiable {
    /// Normal, calm physiological state.
    case stableBaseline = "Calm Baseline"
    
    /// Rising stress levels over time.
    case elevatedAnxiety = "Elevated Anxiety"
    
    /// Rapid spike in heart rate and sweat, drop in skin temp.
    case acuteStress = "Panic / Acute Stress"
    
    var id: String { rawValue }
}

// MARK: - MockDataService

/// Generates realistic mock biometric data for development and demonstration.
struct MockDataService {
    
    // MARK: - Baseline Vitals
    
    /// Comfortable skin temperature starting point (°F)
    private static let baselineTemp: Double = 93.0
    
    /// Baseline Heart Rate Variability (ms)
    private static let baselineHRV: Double = 65.0
    
    /// Baseline Heart Rate (bpm) - Mapped to the 'gasResistance' property for DB backward compatibility
    private static let baselineHR: Double = 65.0
    
    // MARK: - Noise Parameters
    
    private static let tempNoise: Double = 0.2
    private static let hrvNoise: Double = 3.0
    private static let hrNoise: Double = 3.0
    
    // MARK: - Mock Readings Generation
    
    static func generateMockReadings(
        hours: Int = 12,
        scenario: MockScenario = .stableBaseline
    ) -> [EnvironmentalLog] {
        let totalMinutes = hours * 60
        let now = Date()
        let startTime = now.addingTimeInterval(-Double(hours * 3600))
        
        var readings: [EnvironmentalLog] = []
        
        for minute in 0..<totalMinutes {
            let progress = Double(minute) / Double(totalMinutes) // 0.0 → 1.0
            let timestamp = Int(startTime.addingTimeInterval(Double(minute * 60)).timeIntervalSince1970)
            
            let (temp, hrv, hr) = valuesForScenario(scenario, progress: progress)
            
            let noisyTemp = temp + randomNoise(amplitude: tempNoise)
            let noisyHRV = hrv + randomNoise(amplitude: hrvNoise)
            let noisyHR = hr + randomNoise(amplitude: hrNoise)
            
            let reading = EnvironmentalLog(
                id: "mock_\(minute)",
                timestamp: timestamp,
                temperature: noisyTemp,
                humidity: max(0, noisyHRV),      // Mapped to HRV
                gasResistance: max(0, noisyHR),  // Mapped to Heart Rate
                deviceId: "mock_wearable"
            )
            
            readings.append(reading)
        }
        
        return readings
    }
    
    // MARK: - Mock Check-Ins Generation
    
    static func generateMockCheckins(days: Int = 7) -> [UserCheckin] {
        let calendar = Calendar.current
        let today = Date()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        var checkins: [UserCheckin] = []
        let scorePattern = [3, 7, 4, 8, 2, 6, 5, 9, 3, 7, 4, 6, 8, 2]
        
        for day in 0..<days {
            guard let date = calendar.date(byAdding: .day, value: -day, to: today) else { continue }
            
            let dateString = dateFormatter.string(from: date)
            let score = scorePattern[day % scorePattern.count]
            let timestamp = Int(date.timeIntervalSince1970)
            
            let checkin = UserCheckin(
                id: "mock_checkin_\(day)",
                checkinDate: dateString,
                anxietyScore: score,
                timestamp: timestamp
            )
            checkins.append(checkin)
        }
        
        return checkins
    }
    
    // MARK: - Private Helpers
    
    private static func valuesForScenario(
        _ scenario: MockScenario,
        progress: Double
    ) -> (temp: Double, humidity: Double, gas: Double) {
        switch scenario {
        case .stableBaseline:
            let temp = baselineTemp - (0.2 * progress)
            let hrv = baselineHRV - (2.0 * progress)
            let hr = baselineHR + (2.0 * progress)
            return (temp, hrv, hr)
            
        case .elevatedAnxiety:
            let temp = baselineTemp - (1.5 * progress) // Skin temp drops under stress
            let hrv = baselineHRV - (30.0 * progress)   // HRV drops significantly
            let hr = baselineHR + (25.0 * progress)    // HR increases to ~90
            return (temp, hrv, hr)
            
        case .acuteStress:
            let isClimax = progress > 0.8
            let temp = baselineTemp - (isClimax ? 4.0 : 2.0 * progress)
            let hrv = baselineHRV - (isClimax ? 50.0 : 40.0 * progress) // HRV tanks to ~15ms
            let hr = baselineHR + (isClimax ? 55.0 : 30.0 * progress) // HR spikes to ~120
            return (temp, hrv, hr)
        }
    }
    
    private static func randomNoise(amplitude: Double) -> Double {
        Double.random(in: -amplitude...amplitude)
    }
}
