//
//  TimelineView.swift
//  RestCue
//
//  A journal timeline for debriefing anxiety events or interventions
//  and reflecting on triggers and outcomes.
//

import SwiftUI

struct TimelineView: View {
    @State private var interventions: [InterventionLog] = []
    @State private var showAddModal = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var sortNewestFirst = true
    
    private var sortedInterventions: [InterventionLog] {
        interventions.sorted { a, b in
            sortNewestFirst ? a.date > b.date : a.date < b.date
        }
    }
    
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            
            VStack {
                if isLoading && interventions.isEmpty {
                    ProgressView()
                        .padding(.top, 50)
                } else if interventions.isEmpty {
                    VStack(spacing: 16) {
                        IconCircle(systemName: "book.pages.fill", color: AppTheme.secondaryText, size: 60)
                        Text("No Journal Entries")
                            .font(.headline)
                            .foregroundStyle(AppTheme.secondaryText)
                        Text("Reflect on your anxiety triggers, note any interventions, or debrief after a panic attack.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    .padding(.top, 100)
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            if !sortedInterventions.isEmpty {
                                AIInsightCard(interventions: sortedInterventions)
                            }
                            
                            ForEach(sortedInterventions) { log in
                                InterventionCard(log: log) {
                                    Task {
                                        await FirebaseManager.shared.deleteIntervention(log)
                                        await loadInterventions()
                                    }
                                }
                            }
                        }
                        .padding(AppTheme.screenPadding)
                        .padding(.bottom, 100) // Space for tab bar
                    }
                    .refreshable {
                        await loadInterventions()
                    }
                }
                Spacer()
            }
        }
        .navigationTitle("Journal & Debriefs")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        withAnimation {
                            sortNewestFirst.toggle()
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                            .font(.title3)
                            .foregroundStyle(AppTheme.primaryBlue)
                    }
                    
                    Button {
                        showAddModal = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.primaryBlue)
                    }
                }
            }
        }
        .task {
            await loadInterventions()
        }
        .sheet(isPresented: $showAddModal) {
            AddJournalModal { title, note in
                Task {
                    try? await FirebaseManager.shared.saveIntervention(title: title, note: note)
                    await loadInterventions()
                }
            }
        }
    }
    
    private func loadInterventions() async {
        isLoading = true
        do {
            interventions = try await FirebaseManager.shared.fetchAllInterventions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Intervention Card

struct InterventionCard: View {
    let log: InterventionLog
    var onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header: Pin and Date
            HStack(spacing: 12) {
                IconCircle(systemName: "book.pages.fill", color: AppTheme.primaryBlue, size: 36)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(log.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.darkNavy)
                    
                    Text(log.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                
                Button {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.headline)
                        .foregroundStyle(.red.opacity(0.8))
                        .padding(8)
                }
            }
            
            if let note = log.note, !note.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Debrief / Reflection")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.primaryBlue)
                        .textCase(.uppercase)
                        .tracking(1.0)
                    
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.bodyText)
                        .lineSpacing(4)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.primaryBlue.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
        }
        .cardStyle()
    }
}

// MARK: - Add Journal Modal

struct AddJournalModal: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var note = ""
    
    var onSave: (String, String?) -> Void
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Event or Intervention")) {
                    TextField("What happened? (e.g. Panic attack, New Meds)", text: $title)
                }
                
                Section(header: Text("Debrief & Reflection")) {
                    TextEditor(text: $note)
                        .frame(minHeight: 100)
                }
                
                Section {
                    Button {
                        onSave(title, note.isEmpty ? nil : note)
                        dismiss()
                    } label: {
                        Text("Save Journal Entry")
                            .frame(maxWidth: .infinity)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.primaryBlue)
                    }
                    .disabled(title.isEmpty)
                }
            }
            .navigationTitle("New Journal Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - AI Insight Card

struct AIInsightCard: View {
    let interventions: [InterventionLog]
    @State private var insight: String = "Analyzing journal entries..."
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(AppTheme.primaryBlue)
                Text("AI Insight")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .textCase(.uppercase)
                    .tracking(1.0)
            }
            
            Text(insight)
                .font(.subheadline)
                .foregroundStyle(AppTheme.darkNavy)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [AppTheme.primaryBlue.opacity(0.15), AppTheme.calmTeal.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.primaryBlue.opacity(0.3), lineWidth: 1)
        )
        .task(id: interventions.count) {
            insight = "Analyzing journal entries with AI..."
            do {
                insight = try await generateInsight()
            } catch {
                insight = "Could not generate insight at this time."
            }
        }
    }
    
    private func generateInsight() async throws -> String {
        var payload = interventions
        
        // MVP: Inject simulated background threshold alert
        if PreferencesManager.shared.screenTimeEnabled {
            let mockScreenTimeAlert = InterventionLog(
                id: UUID().uuidString,
                title: "Screen Time Alert: Social Media Limit Exceeded",
                note: "Device activity monitor reported user spent over 45 minutes on social media today.",
                timestamp: Int(Date().timeIntervalSince1970)
            )
            payload.insert(mockScreenTimeAlert, at: 0) // Inject at the top so Groq sees it clearly
        }
        
        return try await GroqService.shared.generateInsight(interventions: payload)
    }
}
