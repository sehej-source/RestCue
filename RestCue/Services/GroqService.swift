//
//  GroqService.swift
//  RestCue
//
//  Handles LLM API inference using the Groq API (OpenAI compatible).
//

import Foundation

enum GroqError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case apiError(String)
    case decodingFailed(Error)
    case noChoices
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Groq API URL."
        case .networkError(let error): return "Network error: \(error.localizedDescription)"
        case .apiError(let msg): return "API Error: \(msg)"
        case .decodingFailed(let error): return "Failed to decode API response: \(error.localizedDescription)"
        case .noChoices: return "No response returned from the model."
        }
    }
}

final class GroqService {
    static let shared = GroqService()
    
    // Hardcoded for MVP as per user request
    private let apiKey = "YOUR_GROQ_API_KEY_HERE" // Replace with your actual API key
    private let endpoint = "https://api.groq.com/openai/v1/chat/completions"
    private let defaultModel = "llama-3.1-8b-instant"
    
    private init() {}
    
    // MARK: - Models
    
    struct ChatRequest: Codable {
        let model: String
        let messages: [Message]
        let temperature: Double
        
        struct Message: Codable {
            let role: String
            let content: String
        }
    }
    
    struct ChatResponse: Codable {
        let choices: [Choice]
        
        struct Choice: Codable {
            let message: Message
        }
        
        struct Message: Codable {
            let content: String
        }
    }
    
    // MARK: - API Calls
    
    /// Generates a response for the Chatbot companion.
    func generateChatResponse(history: [ChatMessage], preferences: PreferencesManager) async throws -> String {
        // Step 1: Initialize the base system prompt to define the AI's persona and constraints.
        let userName = preferences.userName.isEmpty ? "Friend" : preferences.userName
        var systemPrompt = "You are RestCue, a compassionate, professional AI mental health companion. Your role is to listen to the user, validate their feelings, and offer brief, actionable grounding exercises when they feel overwhelmed. Keep responses concise (1-3 sentences max). Do not act as a doctor or diagnose them."
        
        systemPrompt += "\nThe user's name is \(userName)."
        
        // Step 2: Inject personalized user data into the system prompt.
        // This ensures the LLM's advice is tailored to the user's specific triggers and symptoms.
        if !preferences.primaryTriggers.isEmpty {
            systemPrompt += " Their common anxiety triggers include: \(preferences.primaryTriggers.joined(separator: ", "))."
        }
        if !preferences.physicalSymptoms.isEmpty {
            systemPrompt += " Their common physical symptoms include: \(preferences.physicalSymptoms.joined(separator: ", "))."
        }
        if !preferences.preferredGrounding.isEmpty {
            systemPrompt += " When overwhelmed, they prefer: \(preferences.preferredGrounding.joined(separator: ", "))."
        }
        if !preferences.medicalHistory.isEmpty {
            systemPrompt += " Note on medical history: \(preferences.medicalHistory)."
        }
        
        // Step 3: Assemble the message history array for the API request.
        // The first message is always the system instruction.
        var messages = [ChatRequest.Message(role: "system", content: systemPrompt)]
        
        // Step 4: Append the conversational history so the LLM has context of the current chat.
        for msg in history {
            messages.append(ChatRequest.Message(role: msg.isUser ? "user" : "assistant", content: msg.content))
        }
        
        // Step 5: Construct the final API request body with a moderate temperature for conversational variance.
        let requestBody = ChatRequest(
            model: defaultModel,
            messages: messages,
            temperature: 0.7
        )
        
        return try await performRequest(requestBody)
    }
    
    /// Generates a debrief insight for the Timeline view based on recent journal entries.
    func generateInsight(interventions: [InterventionLog]) async throws -> String {
        guard !interventions.isEmpty else { return "No journal entries to analyze." }
        
        let systemPrompt = "You are an analytical mental health assistant. Analyze the following recent journal entries/interventions from the user. Provide a 2-3 sentence summary of any patterns, triggers, or progress you see. Keep it encouraging and actionable."
        
        var logsContent = ""
        for (index, log) in interventions.prefix(5).enumerated() {
            logsContent += "\nEntry \(index + 1): Title: \(log.title)"
            if let note = log.note {
                logsContent += " - Note: \(note)"
            }
        }
        
        let requestBody = ChatRequest(
            model: defaultModel,
            messages: [
                ChatRequest.Message(role: "system", content: systemPrompt),
                ChatRequest.Message(role: "user", content: "Here are my recent entries:\n\(logsContent)")
            ],
            temperature: 0.3
        )
        
        return try await performRequest(requestBody)
    }
    /// Generates proactive insights based on biometric correlations and upcoming academic stressors.
    func generateAcademicInsight(
        tempCorrelation: Double,
        hrCorrelation: Double,
        hrvCorrelation: Double,
        upcomingStressors: [String]
    ) async throws -> String {
        let systemPrompt = """
        You are an empathetic, clinical AI assistant inside the 'RestCue' app designed to help college students prevent panic attacks and manage anxiety.
        You are looking at their biometric correlations and their upcoming academic calendar.
        Provide a concise, proactive warning or piece of advice based on these factors. Do NOT be overly generic. 
        Limit your response to 2-3 sentences.
        """
        
        var userContent = "My recent biometric correlations to anxiety:\n"
        userContent += "Skin Temp Correlation: \(String(format: "%.2f", tempCorrelation))\n"
        userContent += "Heart Rate Correlation: \(String(format: "%.2f", hrCorrelation))\n"
        userContent += "HRV Correlation: \(String(format: "%.2f", hrvCorrelation))\n\n"
        
        if upcomingStressors.isEmpty {
            userContent += "I have no major upcoming deadlines tracked."
        } else {
            userContent += "My upcoming academic stressors in the next 14 days:\n"
            upcomingStressors.forEach { userContent += "- \($0)\n" }
        }
        
        let requestBody = ChatRequest(
            model: defaultModel,
            messages: [
                ChatRequest.Message(role: "system", content: systemPrompt),
                ChatRequest.Message(role: "user", content: userContent)
            ],
            temperature: 0.4
        )
        
        return try await performRequest(requestBody)
    }
    
    // MARK: - Core Request Logic
    
    private func performRequest(_ requestData: ChatRequest) async throws -> String {
        guard let url = URL(string: endpoint) else { throw GroqError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.httpBody = try JSONEncoder().encode(requestData)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GroqError.apiError("Unknown response")
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Attempt to read error message from Groq
            if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorDict = errorJson["error"] as? [String: Any],
               let msg = errorDict["message"] as? String {
                throw GroqError.apiError("Code \(httpResponse.statusCode): \(msg)")
            }
            throw GroqError.apiError("HTTP status code \(httpResponse.statusCode)")
        }
        
        do {
            let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
            guard let choice = decoded.choices.first else { throw GroqError.noChoices }
            return choice.message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            throw GroqError.decodingFailed(error)
        }
    }
}
