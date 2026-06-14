//
//  ChatbotView.swift
//  RestCue
//
//  The AI Chatbot interface for users to talk to their mental health companion.
//

import SwiftUI

struct ChatbotView: View {
    @Binding var selectedTab: AppTab
    @State private var viewModel = ChatbotViewModel()
    @State private var inputText: String = ""
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            ZStack {
                VStack(spacing: 4) {
                    Text("AI Companion")
                        .font(.headline)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text("Always here to listen")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                
                HStack {
                    Spacer()
                    Button {
                        selectedTab = .home
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.subtleBorder)
                    }
                }
                .padding(.trailing, 16)
            }
            .padding(.top, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .background(AppTheme.background)
            
            Divider()
            
            // Messages List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                        
                        if viewModel.isTyping {
                            TypingIndicator()
                                .id("typingIndicator")
                        }
                    }
                    .padding()
                }
                .background(AppTheme.background)
                .onChange(of: viewModel.messages.count) { _ in
                    scrollToBottom(proxy: proxy)
                }
                .onChange(of: viewModel.isTyping) { _ in
                    scrollToBottom(proxy: proxy)
                }
            }
            
            // Input Area
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: 12) {
                    TextField("Message...", text: $inputText)
                        .focused($isInputFocused)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.05))
                        .clipShape(Capsule())
                    
                    Button {
                        let text = inputText
                        inputText = ""
                        viewModel.sendMessage(text)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(inputText.trimmingCharacters(in: .whitespaces).isEmpty ? AppTheme.subtleBorder : AppTheme.primaryBlue)
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()
                .padding(.bottom, isInputFocused ? 64 : 90)
                .background(AppTheme.cardWhite)
            }
        }
        .navigationBarHidden(true)
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation {
            if viewModel.isTyping {
                proxy.scrollTo("typingIndicator", anchor: .bottom)
            } else if let last = viewModel.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser { Spacer() }
            
            Text(message.content)
                .font(.body)
                .foregroundStyle(message.isUser ? .white : AppTheme.bodyText)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    message.isUser ? AppTheme.primaryGradient : LinearGradient(colors: [AppTheme.cardWhite, AppTheme.cardWhite], startPoint: .top, endPoint: .bottom)
                )
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(message.isUser ? Color.clear : AppTheme.subtleBorder, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
            
            if !message.isUser { Spacer() }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var pulse = false
    
    var body: some View {
        HStack {
            HStack(spacing: 4) {
                Circle()
                    .fill(AppTheme.secondaryText.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .scaleEffect(pulse ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(0.0), value: pulse)
                
                Circle()
                    .fill(AppTheme.secondaryText.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .scaleEffect(pulse ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(0.2), value: pulse)
                
                Circle()
                    .fill(AppTheme.secondaryText.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .scaleEffect(pulse ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(0.4), value: pulse)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(AppTheme.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppTheme.subtleBorder, lineWidth: 1)
            )
            
            Spacer()
        }
        .onAppear {
            pulse = true
        }
    }
}

#Preview {
    ChatbotView(selectedTab: .constant(.chat))
}
