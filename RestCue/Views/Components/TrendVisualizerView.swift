//
//  TrendVisualizerView.swift
//  RestCue
//
//  A dual-axis interactive chart overlaying subjective anxiety scores
//  with physical environmental metrics (Temp, Humidity, Air Quality).
//

import SwiftUI
import Charts

struct TrendDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let anxietyScore: Int
    let roomTemp: Double
    let skinTemp: Double
    let hrv: Double
    let heartRate: Double
    let humidity: Double
    let bsecIaq: Double
    let voc: Double
}

enum EnvironmentMetric: String, CaseIterable, Identifiable {
    case roomTemp = "Room Temp"
    case skinTemp = "Skin Temp"
    case humidity = "Humidity"
    case bsecIaq = "Air Quality"
    case voc = "VOC"
    case hrv = "HRV"
    case heartRate = "Heart Rate"
    
    var id: String { rawValue }
    
    var color: Color {
        switch self {
        case .roomTemp: return AppTheme.goldenAmber
        case .skinTemp: return AppTheme.warmCoral
        case .humidity: return AppTheme.lightBlue
        case .bsecIaq: return AppTheme.calmTeal
        case .voc: return AppTheme.secondaryText
        case .hrv: return AppTheme.primaryBlue
        case .heartRate: return AppTheme.warmCoral
        }
    }
}

struct TrendVisualizerView: View {
    let data: [TrendDataPoint]
    var appleWatchInsightsEnabled: Bool = true
    
    @State private var selectedMetric: EnvironmentMetric = .roomTemp
    @State private var selectedDate: Date?
    
    private var availableMetrics: [EnvironmentMetric] {
        if appleWatchInsightsEnabled {
            return EnvironmentMetric.allCases
        } else {
            return [.roomTemp, .humidity, .bsecIaq, .voc]
        }
    }
    
    // For rendering to PDF without interaction
    var isStaticExport: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            if !isStaticExport {
                // Metric Switcher
                Picker("Metric", selection: $selectedMetric) {
                    ForEach(availableMetrics) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, 8)
            }
            
            // The Interactive Chart
            Chart {
                ForEach(data) { point in
                    // Left Axis: Anxiety Score (Bar)
                    BarMark(
                        x: .value("Date", point.date),
                        y: .value("Anxiety", point.anxietyScore)
                    )
                    .foregroundStyle(AppTheme.darkNavy.opacity(0.15))
                    .cornerRadius(4)
                    
                    // Right Axis: Environment Metric (Line + Point)
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue, metricValue(for: point))
                    )
                    .foregroundStyle(selectedMetric.color)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                    .interpolationMethod(.monotone)
                    
                    PointMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue, metricValue(for: point))
                    )
                    .foregroundStyle(selectedMetric.color)
                }
                
                // Interactive Tooltip Overlay
                if !isStaticExport, let selectedDate = selectedDate, let match = data.first(where: { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }) {
                    RuleMark(
                        x: .value("Selected", match.date)
                    )
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    .annotation(position: .top, alignment: .center) {
                        tooltipView(for: match)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                    AxisGridLine()
                }
            }
            .chartYAxis {
                // Left Axis for Anxiety (1-10)
                AxisMarks(position: .leading, values: [0, 2, 4, 6, 8, 10]) { value in
                    AxisValueLabel()
                    AxisGridLine()
                }
                
                // Right Axis for Environment
                AxisMarks(position: .trailing) { value in
                    if let number = value.as(Double.self) {
                        AxisValueLabel(formatMetric(number))
                    }
                }
            }
            .chartXSelection(value: $selectedDate)
            .frame(height: 250)
            
            if !isStaticExport {
                // Legend
                HStack {
                    Circle().fill(AppTheme.darkNavy.opacity(0.3)).frame(width: 8, height: 8)
                    Text("Anxiety Score (Left)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    
                    Spacer()
                    
                    Circle().fill(selectedMetric.color).frame(width: 8, height: 8)
                    Text("\(selectedMetric.rawValue) (Right)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
        .padding()
        .background(isStaticExport ? Color.white : AppTheme.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius))
        .shadow(color: isStaticExport ? .clear : AppTheme.cardShadowColor, radius: AppTheme.cardShadowRadius, y: AppTheme.cardShadowY)
    }
    
    // MARK: - Helpers
    
    private func metricValue(for point: TrendDataPoint) -> Double {
        switch selectedMetric {
        case .roomTemp: return point.roomTemp
        case .skinTemp: return point.skinTemp
        case .humidity: return point.humidity
        case .bsecIaq: return point.bsecIaq
        case .voc: return point.voc
        case .hrv: return point.hrv
        case .heartRate: return point.heartRate
        }
    }
    
    private func formatMetric(_ value: Double) -> String {
        switch selectedMetric {
        case .roomTemp: return String(format: "%.1f°F", value)
        case .skinTemp: return String(format: "%.1f°F", value)
        case .humidity: return String(format: "%.0f%%", value)
        case .bsecIaq: return String(format: "%.0f IAQ", value)
        case .voc: return String(format: "%.0f kOhms", value)
        case .hrv: return String(format: "%.0f ms", value)
        case .heartRate: return String(format: "%.0f bpm", value)
        }
    }
    
    private func tooltipView(for point: TrendDataPoint) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(point.date.formatted(date: .abbreviated, time: .omitted))
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            
            Text("Anxiety: \(point.anxietyScore)/10")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.darkNavy)
            
            Text("\(selectedMetric.rawValue): \(formatMetric(metricValue(for: point)))")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(selectedMetric.color)
        }
        .padding(8)
        .background(AppTheme.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
    }
}
