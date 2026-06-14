//
//  GroundingEngine.swift
//  RestCue
//
//  Algorithm A — Contextual Grounding Engine
//  Analyzes environmental sensor trends to generate cognitive reattribution messages.
//  Helps users understand that their panic symptoms may be caused by room conditions,
//  not a genuine emergency.
//

import Foundation

// MARK: - GroundingEngine

/// The contextual grounding engine (Algorithm A).
///
/// Analyzes a time-series of environmental readings to detect room conditions that
/// could trigger panic-like symptoms (temperature rise, stagnant air, high humidity).
/// Generates empathetic, clinically-informed grounding messages that reattribute
/// physical sensations to environmental causes based on personalized baseline thresholds.
struct GroundingEngine {
    
    // MARK: - Core Algorithm
    
    /// Generates a contextual grounding message based on environmental sensor trends.
    ///
    /// Compares the current reading against the user's personalized `PreferencesManager`
    /// thresholds to detect:
    /// - **Temperature rise**: Exceeding the user's comfortable temperature limit.
    /// - **Stagnant air**: Gas resistance dropping below the user's acceptable limit.
    /// - **High humidity**: Humidity climbing above the user's comfortable limit.
    ///
    /// - Parameter logs: Array of `EnvironmentalLog` entries, sorted oldest → newest.
    ///   Must contain at least 2 entries for trend analysis.
    /// - Returns: A grounding message string suitable for display during a panic event.
    static func generateContextualGrounding(from logs: [EnvironmentalLog]) -> String {
        // Insufficient data — fall back to a generic grounding prompt
        guard logs.count >= 2 else {
            return "Take a deep breath. You are safe. Let's focus on your breathing right now."
        }
        
        let rightNow = logs[logs.count - 1]
        let fourHoursAgo = logs[0]
        
        let prefs = PreferencesManager.shared
        
        // Evaluate against personalized baseline thresholds
        // Note: logs reuse 'temperature', 'humidity', and 'gasResistance' properties
        // to map to Skin Temp, HRV, and Heart Rate respectively.
        
        // Check if temperature is elevated compared to a generic baseline offset.
        let isHot = rightNow.temperature > prefs.baselineHRV + 5.0
        
        // Calculate the change in temperature over the 4-hour window.
        let tempDelta = rightNow.temperature - fourHoursAgo.temperature
        
        // Check if HRV has dropped below the user's healthy baseline (indicating stress).
        let isHRVDropped = rightNow.humidity < prefs.baselineHRV
        
        // Check if resting heart rate has spiked above the user's healthy baseline.
        let isHRSpiked = rightNow.gasResistance > prefs.baselineHeartRate
        
        // Build an array of human-readable insights based on the triggered physiological markers.
        var insights: [String] = []
        
        if isHot || tempDelta >= 2.0 {
            insights.append("your skin temperature rose slightly")
        }
        
        if isHRVDropped {
            insights.append("your heart rate variability (HRV) dropped below your baseline")
        }
        
        if isHRSpiked {
            insights.append("your resting heart rate became elevated")
        }
        
        // If no physiological triggers are detected, reassure the user with a stability message.
        if insights.isEmpty {
            return """
            Take a deep breath. Your vitals are completely stable right now. \
            This means your panic is an internal wave passing through—it will pass, and you are \
            completely safe. Let's do a grounding exercise.
            """
        }
        
        // Compose the full contextual grounding message
        let joinedInsights = insights.joined(separator: " and ")
        
        return """
        Take a deep breath. Notice the physical space around you. You are completely safe. \
        Right now, your body is experiencing a normal stress response because \
        recently, \(joinedInsights). Your hyper-sensitive nervous system is misinterpreting \
        this physiological shift as an emergency. It is not an emergency. \
        Let's reset your nervous system together.
        """
    }
}
