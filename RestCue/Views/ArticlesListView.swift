//
//  ArticlesListView.swift
//  RestCue
//
//  A curated library of mental health articles for patients, integrated with live NewsAPI.
//

import SwiftUI

// MARK: - Patient Article Store

struct PatientArticle: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let iconName: String
    let color: Color
    let content: String
    var url: String? = nil
    var imageUrl: String? = nil
}

enum PatientArticleStore {
    static let articles: [PatientArticle] = [
        PatientArticle(
            title: "Understanding Anxiety",
            subtitle: "What is happening in your body?",
            iconName: "brain.head.profile",
            color: AppTheme.primaryBlue,
            content: """
            Anxiety is a natural human response to stress or danger. It's your body's alarm system.
            
            When you experience a panic attack, your "fight or flight" response is triggered even when there is no immediate physical danger. This releases adrenaline, causing your heart to race, your breathing to become shallow, and your muscles to tense up.
            
            Remember: Your alarm system is just misfiring. You are safe. The feeling will pass.
            """
        ),
        PatientArticle(
            title: "The Power of Box Breathing",
            subtitle: "How to hack your nervous system",
            iconName: "wind",
            color: AppTheme.calmTeal,
            content: """
            Box breathing is a technique used by athletes and first responders to quickly calm their nervous system.
            
            By consciously controlling your breath, you signal to your brain that you are safe, which stops the release of stress hormones.
            
            The technique is simple:
            1. Inhale for 4 seconds
            2. Hold for 4 seconds
            3. Exhale for 4 seconds
            4. Hold for 4 seconds
            
            Use the Breathing Tool in the Discover tab anytime you feel overwhelmed.
            """
        ),
        PatientArticle(
            title: "5-4-3-2-1 Grounding",
            subtitle: "Bringing your mind back to the present",
            iconName: "hand.raised.fill",
            color: AppTheme.goldenAmber,
            content: """
            When anxiety pulls your mind into the future or the past, grounding techniques bring you back to the present moment.
            
            Look around and identify:
            - 5 things you can see
            - 4 things you can physically feel
            - 3 things you can hear
            - 2 things you can smell
            - 1 thing you can taste
            
            This interrupts the anxiety loop and forces your brain to process sensory input instead of panic.
            """
        ),
        PatientArticle(
            title: "When to Seek Help",
            subtitle: "Knowing when to talk to a professional",
            iconName: "stethoscope",
            color: AppTheme.warmCoral,
            content: """
            It's okay to not be okay. If anxiety or night terrors are interfering with your daily life, school, or relationships, it may be time to seek professional help.
            
            Therapists can provide you with cognitive behavioral tools (CBT) tailored to your specific triggers. You don't have to face this alone.
            
            Use the "Find Nearby Centers" map in the Discover tab to locate professionals in your area.
            """
        )
    ]
}

// MARK: - Articles List View

struct ArticlesListView: View {
    @State private var articles: [PatientArticle] = PatientArticleStore.articles
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if isLoading {
                    ProgressView("Loading latest news...")
                        .padding()
                }
                
                ForEach(articles) { article in
                    if let urlString = article.url, let url = URL(string: urlString) {
                        Link(destination: url) {
                            articleRow(article)
                        }
                        .buttonStyle(.plain)
                    } else {
                        NavigationLink {
                            ArticleDetailView(article: article)
                        } label: {
                            articleRow(article)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.top, 16)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Mental Health Library")
        .navigationBarTitleDisplayMode(.large)
        .task {
            await loadNews()
        }
        .alert("News API Error", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Unknown error")
        }
    }
    
    private func loadNews() async {
        guard articles.count == PatientArticleStore.articles.count else { return }
        await MainActor.run { isLoading = true }
        do {
            let fetched = try await NewsService.shared.fetchMentalHealthNews()
            await MainActor.run {
                if fetched.isEmpty {
                    self.errorMessage = "No articles returned from NewsAPI."
                } else {
                    self.articles = PatientArticleStore.articles + fetched
                }
                isLoading = false
            }
        } catch {
            print("Failed to fetch news: (error)")
            await MainActor.run { 
                self.errorMessage = error.localizedDescription
                isLoading = false 
            }
        }
    }
    
    private func articleRow(_ article: PatientArticle) -> some View {
        HStack(spacing: 16) {
            IconCircle(systemName: article.iconName, color: article.color, size: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(article.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.darkNavy)
                    .lineLimit(1)
                
                Text(article.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundStyle(AppTheme.subtleBorder)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Article Detail View

struct ArticleDetailView: View {
    let article: PatientArticle
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 16) {
                    IconCircle(systemName: article.iconName, color: article.color, size: 56)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(article.title)
                            .font(.title2.bold())
                            .foregroundStyle(AppTheme.darkNavy)
                        
                        Text(article.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .padding(.top, 16)
                
                Divider()
                
                // Content
                Text(article.content)
                    .font(.body)
                    .foregroundStyle(AppTheme.bodyText)
                    .lineSpacing(6)
            }
            .padding(.horizontal, AppTheme.screenPadding)
            .padding(.bottom, 40)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - NewsService

struct NewsDataResponse: Codable {
    let status: String
    let totalResults: Int?
    let results: [NewsDataArticle]?
}

struct NewsDataArticle: Codable {
    let article_id: String?
    let link: String?
    let title: String?
    let description: String?
    let image_url: String?
    let source_name: String?
}

class NewsService {
    static let shared = NewsService()
    let apiKey = "pub_cc397db4ea8447f8a544a1dbe539d333"
    
    func fetchMentalHealthNews() async throws -> [PatientArticle] {
        let urlString = "https://newsdata.io/api/1/news?apikey=\(apiKey)&q=mental%20health%20OR%20anxiety&language=en"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36", forHTTPHeaderField: "User-Agent")
        
        let (data, responseRaw) = try await URLSession.shared.data(for: request)
        if let httpResponse = responseRaw as? HTTPURLResponse, httpResponse.statusCode != 200 {
            print("NewsData API returned status code: \(httpResponse.statusCode)")
            if let errorString = String(data: data, encoding: .utf8) {
                print("Error Details: \(errorString)")
            }
        }
        
        let response = try JSONDecoder().decode(NewsDataResponse.self, from: data)
        
        guard let validArticles = response.results else { return [] }
        
        return validArticles
            .filter { $0.title != nil && $0.link != nil }
            .prefix(15)
            .map { article in
                PatientArticle(
                    title: article.title ?? "Unknown Title",
                    subtitle: article.description ?? article.source_name ?? "Recent Mental Health News",
                    iconName: "newspaper.fill",
                    color: AppTheme.primaryBlue,
                    content: "Read full article on the web.",
                    url: article.link,
                    imageUrl: article.image_url
                )
            }
    }
}

#Preview {
    NavigationStack {
        ArticlesListView()
    }
}
