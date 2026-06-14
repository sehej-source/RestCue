//
//  ChatbotViewModel.swift
//  RestCue
//
//  ViewModel for the AI Companion Chatbot. Simulates an AI responding to the user
//  while using data from their personalization profile.
//

import SwiftUI

@Observable
class ChatbotViewModel {
    
    var messages: [ChatMessage] = []
    var isTyping: Bool = false
    
    // Dependencies
    private let preferences = PreferencesManager.shared
    
    init() {
        // Send a personalized greeting based on onboarding data
        let grounding = preferences.preferredGrounding.first ?? "breathing exercises"
        let initialMessage = "Hi there. I'm your RestCue companion. I see you prefer \(grounding.lowercased()) when you're overwhelmed. How are you feeling today?"
        
        messages.append(ChatMessage(content: initialMessage, isUser: false))
    }
    
    func sendMessage(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        // 1. Add User Message
        let userMsg = ChatMessage(content: text, isUser: true)
        messages.append(userMsg)
        
        // 2. Simulate AI Processing
        isTyping = true
        
        Task {
            do {
                let response = try await GroqService.shared.generateChatResponse(
                    history: self.messages,
                    preferences: self.preferences
                )
                
                await MainActor.run {
                    self.messages.append(ChatMessage(content: response, isUser: false))
                    self.isTyping = false
                }
            } catch {
                await MainActor.run {
                    self.messages.append(ChatMessage(content: "I'm having trouble connecting right now. Please check your network.", isUser: false))
                    self.isTyping = false
                }
            }
        }
    }
    
}


