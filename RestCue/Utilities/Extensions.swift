import Foundation

// MARK: - Date Extensions

extension Date {
    /// Returns formatted date string like "Saturday, June 13"
    var formattedFullDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: self)
    }
    
    /// Returns formatted date string like "Jun 13"
    var formattedShortDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: self)
    }
    
    /// Returns date string for check-in key: "YYYY-MM-DD"
    var checkinDateKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
    
    /// Returns the start of today at midnight
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
    
    /// Returns a date N hours ago from this date
    func hoursAgo(_ hours: Int) -> Date {
        Calendar.current.date(byAdding: .hour, value: -hours, to: self) ?? self
    }
    
    /// Returns midnight (12:00 AM) of this date
    var midnight: Date {
        startOfDay
    }
    
    /// Returns 7:00 AM of this date
    var sevenAM: Date {
        Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: self) ?? self
    }
    
    /// Returns Unix timestamp as Int
    var unixTimestamp: Int {
        Int(timeIntervalSince1970)
    }
}

// MARK: - Double Extensions

extension Double {
    /// Formats a temperature value with one decimal place and °F suffix
    var temperatureString: String {
        String(format: "%.1f°F", self)
    }
    
    /// Formats humidity with no decimal places and % suffix
    var humidityString: String {
        String(format: "%.0f%%", self)
    }
    
    /// Formats HRV with zero decimal places and ms suffix
    var hrvString: String {
        String(format: "%.0f ms", self)
    }
    
    /// Formats Heart Rate with no decimal places and bpm suffix
    var heartRateString: String {
        String(format: "%.0f bpm", self)
    }
    
    /// Converts gas resistance to a qualitative air quality label
    var airQualityLabel: String {
        switch self {
        case 200_000...: return "Excellent"
        case 150_000..<200_000: return "Good"
        case 100_000..<150_000: return "Fair"
        case 50_000..<100_000: return "Poor"
        default: return "Very Poor"
        }
    }
    
    /// Returns color for air quality based on gas resistance
    var airQualityColor: String {
        switch self {
        case 150_000...: return "good"    // green
        case 100_000..<150_000: return "fair"  // amber
        default: return "poor"            // coral
        }
    }
}

// MARK: - Greeting Helper

func timeBasedGreeting() -> String {
    let hour = Calendar.current.component(.hour, from: Date())
    switch hour {
    case 0..<12: return "Good morning"
    case 12..<17: return "Good afternoon"
    default: return "Good evening"
    }
}
