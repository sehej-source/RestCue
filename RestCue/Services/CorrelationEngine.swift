//
//  CorrelationEngine.swift
//  RestCue
//
//  Algorithm B — Pearson Correlation Engine
//  Computes statistical correlations between environmental conditions and anxiety scores
//  to identify environmental triggers over time.
//

import Foundation

// MARK: - CorrelationEngine

/// The Pearson Correlation engine (Algorithm B).
///
/// Performs statistical analysis to quantify the relationship between nightly
/// environmental conditions (temperature, air quality) and next-day anxiety levels.
/// Generates clinically-informed summaries for user education and self-awareness.
struct CorrelationEngine {
    
    // MARK: - Correlation Strength Thresholds
    
    /// |r| > 0.7 indicates a strong linear relationship.
    private static let strongThreshold: Double = 0.7
    
    /// |r| > 0.4 indicates a moderate linear relationship.
    private static let moderateThreshold: Double = 0.4
    
    /// |r| > 0.2 indicates a weak but detectable linear relationship.
    private static let weakThreshold: Double = 0.2
    
    /// Minimum number of data points required for a meaningful correlation.
    private static let minimumSampleSize: Int = 5
    
    // MARK: - Pearson Correlation Coefficient
    
    /// Calculates the Pearson correlation coefficient between two arrays of values.
    ///
    /// The Pearson r measures the linear relationship between two variables,
    /// ranging from -1.0 (perfect inverse) to +1.0 (perfect positive).
    ///
    /// - Parameters:
    ///   - envVariables: Array of environmental variable values (e.g., max nightly temperature)
    ///   - anxietyScores: Array of corresponding anxiety scores
    /// - Returns: Pearson r value, or 0 if insufficient data or zero variance
    static func calculateCorrelation(envVariables: [Double], anxietyScores: [Double]) -> Double {
        let n = envVariables.count
        
        // Ensure we have enough data points to compute a meaningful correlation.
        // Also ensure the two data sets match in length (paired data).
        guard n >= minimumSampleSize else { return 0 }
        guard n == anxietyScores.count else { return 0 }
        
        // Step 1: Calculate the mean (average) of each variable set.
        let meanX = envVariables.reduce(0, +) / Double(n)
        let meanY = anxietyScores.reduce(0, +) / Double(n)
        
        // Step 2: Calculate Pearson components (covariance and variances).
        var numerator: Double = 0
        var denominatorX: Double = 0
        var denominatorY: Double = 0
        
        for i in 0..<n {
            // Compute the deviation of each data point from the mean.
            let diffX = envVariables[i] - meanX
            let diffY = anxietyScores[i] - meanY
            
            // The numerator accumulates the product of deviations (covariance).
            numerator += diffX * diffY
            
            // The denominators accumulate the squared deviations (variance).
            denominatorX += diffX * diffX
            denominatorY += diffY * diffY
        }
        
        // Step 3: Guard against division by zero.
        // If there is zero variance in either variable (e.g. temperature is always exactly the same),
        // correlation cannot be computed.
        guard denominatorX != 0 && denominatorY != 0 else { return 0 }
        
        // Step 4: Final Pearson formula: Covariance(X, Y) / (StdDev(X) * StdDev(Y))
        return numerator / sqrt(denominatorX * denominatorY)
    }
    
    // MARK: - Correlation Classification
    
    /// Classifies the strength of a correlation coefficient into a human-readable label.
    ///
    /// - Parameter r: The Pearson correlation coefficient
    /// - Returns: A tuple with a descriptive label and whether the correlation is statistically significant
    static func classifyStrength(_ r: Double) -> (label: String, isSignificant: Bool) {
        let magnitude = abs(r)
        
        if magnitude > strongThreshold {
            return ("Strong Trigger", true)
        } else if magnitude > moderateThreshold {
            return ("Moderate Link", true)
        } else if magnitude > weakThreshold {
            return ("Weak Link", false)
        } else {
            return ("No Significant Link", false)
        }
    }
    
    // MARK: - Clinical Summary Generation
    
    /// Generates a plain-text clinical summary explaining the correlation findings.
    ///
    /// Produces an empathetic, educational explanation of how environmental conditions
    /// correlate with the user's anxiety levels, suitable for sharing with a therapist
    /// or for personal self-awareness.
    ///
    /// - Parameters:
    ///   - tempCorrelation: Pearson r for temperature vs. anxiety
    ///   - gasCorrelation: Pearson r for gas resistance (air quality) vs. anxiety
    ///   - totalNights: Total number of nights analyzed
    ///   - highAnxietyNights: Number of nights where anxiety score exceeded the median
    /// - Returns: A multi-sentence clinical summary string
    static func generateClinicalSummary(
        tempCorrelation: Double,
        gasCorrelation: Double,
        totalNights: Int,
        highAnxietyNights: Int
    ) -> String {
        let tempClassification = classifyStrength(tempCorrelation)
        let gasClassification = classifyStrength(gasCorrelation)
        
        var summary = "Based on \(totalNights) nights of data (\(highAnxietyNights) with elevated anxiety):\n\n"
        
        // Temperature analysis
        summary += "🌡️ Temperature: \(tempClassification.label) "
        summary += "(r = \(String(format: "%.2f", tempCorrelation))). "
        
        if tempClassification.isSignificant {
            if tempCorrelation > 0 {
                summary += "Higher bedroom temperatures overnight are associated with higher morning anxiety scores. "
                summary += "Consider keeping your room cooler (65-68°F is optimal for sleep).\n\n"
            } else {
                summary += "Lower bedroom temperatures overnight are associated with higher anxiety scores. "
                summary += "Consider maintaining a comfortable warmth in your bedroom.\n\n"
            }
        } else {
            summary += "Bedroom temperature does not appear to significantly affect your anxiety levels.\n\n"
        }
        
        // Gas resistance / air quality analysis
        summary += "💨 Air Quality: \(gasClassification.label) "
        summary += "(r = \(String(format: "%.2f", gasCorrelation))). "
        
        if gasClassification.isSignificant {
            if gasCorrelation < 0 {
                summary += "Poor air quality (stagnant, poorly ventilated air) overnight is associated with higher morning anxiety. "
                summary += "Try cracking a window or running a fan before bed to improve ventilation.\n\n"
            } else {
                summary += "Better air quality overnight correlates with higher anxiety scores, which is unusual. "
                summary += "Other factors may be at play.\n\n"
            }
        } else {
            summary += "Air quality does not appear to significantly affect your anxiety levels.\n\n"
        }
        
        // Overall guidance
        if tempClassification.isSignificant || gasClassification.isSignificant {
            summary += "📋 These patterns suggest your environment may be contributing to your anxiety. "
            summary += "Share this report with your therapist or healthcare provider for personalized guidance."
        } else {
            summary += "📋 Your environmental conditions do not show a strong link to your anxiety patterns. "
            summary += "Your triggers may be more psychological or situational. Continue tracking for a clearer picture."
        }
        
        return summary
    }
    
    // MARK: - AI Suggestions Generation
    
    /// Generates actionable AI suggestions based on biometric correlations.
    ///
    /// - Parameters:
    ///   - tempCorrelation: Pearson r for Skin Temp vs. Anxiety
    ///   - hrCorrelation: Pearson r for Heart Rate vs. Anxiety
    ///   - hrvCorrelation: Pearson r for HRV vs. Anxiety
    /// - Returns: A conversational AI-generated suggestion.
    static func generateAISuggestions(
        tempCorrelation: Double,
        hrCorrelation: Double,
        hrvCorrelation: Double
    ) -> String {
        var suggestions: [String] = []
        
        let tempClassification = classifyStrength(tempCorrelation)
        let hrClassification = classifyStrength(hrCorrelation)
        let hrvClassification = classifyStrength(hrvCorrelation)
        
        if hrvClassification.isSignificant && hrvCorrelation < 0 {
            suggestions.append("Your HRV tends to drop significantly on high-anxiety nights. To improve autonomic resilience, consider doing a 5-minute Box Breathing exercise right before sleep.")
        }
        
        if hrClassification.isSignificant && hrCorrelation > 0 {
            suggestions.append("Your resting heart rate is elevated during stressful nights. Try turning on Sleep Mode to limit notifications, and perform a progressive muscle relaxation routine to calm your nervous system.")
        }
        
        if tempClassification.isSignificant && tempCorrelation > 0 {
            suggestions.append("Higher nighttime skin temperatures correlate with your anxiety peaks. Consider setting your room thermostat lower (around 65°F) or using cooling blankets.")
        }
        
        if suggestions.isEmpty {
            return "Keep tracking your vitals! Your AI companion needs a bit more consistent data to confidently recommend personalized coping mechanisms."
        }
        
        return suggestions.joined(separator: "\n\n")
    }
}
