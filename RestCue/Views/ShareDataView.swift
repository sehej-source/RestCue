//
//  ShareDataView.swift
//  RestCue
//
//  Allows the user to share their clinical data via a generated PDF
//  or via a temporary, secure 24-hour access code (HIPAA-friendly).
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct ShareDataView: View {
    @State private var pdfURL: URL?
    @State private var isGeneratingPDF = false
    @State private var showShareSheet = false
    
    @State private var secureCode: String?
    @State private var isGeneratingCode = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                Text("Share with your Provider")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.darkNavy)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top)
                
                // 1. PDF Export Section
                pdfExportSection
                
                // 2. Secure Code Section
                secureCodeSection
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Clinical Export")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                ShareSheet(activityItems: [url])
            }
        }
    }
    
    // MARK: - PDF Export
    
    private var pdfExportSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                IconCircle(systemName: "doc.text.fill", color: AppTheme.primaryBlue, size: 44)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("1-Click Clinical PDF")
                        .font(.headline)
                    Text("Standardized report for therapists.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.softGreen)
                    Text("Includes Dual-Axis Proof Graph")
                        .font(.subheadline)
                }
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.softGreen)
                    Text("Includes 7-Day Event Log")
                        .font(.subheadline)
                }
            }
            .padding(.vertical, 8)
            
            Button {
                generatePDF()
            } label: {
                HStack {
                    if isGeneratingPDF {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text(isGeneratingPDF ? "Generating..." : "Generate Provider PDF")
                        .fontWeight(.semibold)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.primaryGradient)
                .clipShape(Capsule())
            }
            .disabled(isGeneratingPDF)
        }
        .cardStyle()
    }
    
    private func generatePDF() {
        isGeneratingPDF = true
        
        Task {
            // Fetch data needed for the PDF
            let aggregates = try? await FirebaseManager.shared.fetchNightlyAggregates()
            let trendData = (aggregates ?? []).map { agg in
                TrendDataPoint(
                    date: agg.date,
                    anxietyScore: agg.anxietyScore,
                    roomTemp: agg.roomTemp,
                    skinTemp: agg.skinTemp,
                    hrv: agg.minHRV,
                    heartRate: agg.avgHR,
                    humidity: agg.avgHumidity,
                    bsecIaq: agg.avgBsecIaq,
                    voc: agg.avgVoc
                )
            }.sorted { $0.date < $1.date }
            
            // Render on main thread
            await MainActor.run {
                let dateRangeStr = "Last 7 Days" // Defaulted for MVP
                let reportView = PDFReportView(
                    patientName: "Alex Doe",
                    dateRange: dateRangeStr,
                    trendData: trendData
                )
                
                if let url = PDFGenerator.render(view: reportView) {
                    self.pdfURL = url
                    self.showShareSheet = true
                }
                self.isGeneratingPDF = false
            }
        }
    }
    
    // MARK: - Secure Provider Code
    
    private var secureCodeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                IconCircle(systemName: "lock.shield.fill", color: AppTheme.calmTeal, size: 44)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Secure Web Access")
                        .font(.headline)
                    Text("HIPAA-friendly temporary access link.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            
            Divider()
            
            Text("Generate a 6-digit code or QR code that your provider can use to view your live interactive charts for 24 hours.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.bodyText)
                .lineSpacing(4)
            
            if let code = secureCode {
                // Show Generated Code & QR
                VStack(spacing: 16) {
                    Text(code)
                        .font(.system(size: 40, weight: .heavy, design: .monospaced))
                        .foregroundStyle(AppTheme.darkNavy)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(AppTheme.iconCircleBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    if let qrImage = generateQRCode(from: "https://restcue.app/p/\(code)") {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 150)
                    }
                    
                    Text("Code expires in 24 hours")
                        .font(.caption)
                        .foregroundStyle(AppTheme.warmCoral)
                }
                .padding(.top, 8)
            } else {
                Button {
                    generateCode()
                } label: {
                    HStack {
                        if isGeneratingCode {
                            ProgressView()
                        } else {
                            Image(systemName: "key.fill")
                        }
                        Text(isGeneratingCode ? "Generating..." : "Generate Access Code")
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(AppTheme.primaryBlue)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.lightBlue)
                    .clipShape(Capsule())
                }
                .disabled(isGeneratingCode)
                .padding(.top, 8)
            }
        }
        .cardStyle()
    }
    
    private func generateCode() {
        isGeneratingCode = true
        Task {
            do {
                let code = try await FirebaseManager.shared.generateSecureShareCode()
                await MainActor.run {
                    self.secureCode = code
                    self.isGeneratingCode = false
                }
            } catch {
                await MainActor.run {
                    self.isGeneratingCode = false
                }
            }
        }
    }
    
    // MARK: - QR Code Generation
    
    private func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        filter.message = Data(string.utf8)
        
        if let outputImage = filter.outputImage {
            if let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
                return UIImage(cgImage: cgImage)
            }
        }
        return nil
    }
}
