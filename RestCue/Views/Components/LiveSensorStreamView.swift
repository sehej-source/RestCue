//
//  LiveSensorStreamView.swift
//  RestCue
//
//  Displays the latest sensor data retrieved from Firebase Realtime Database.
//

import SwiftUI

struct LiveSensorStreamView: View {
    @State private var reading: EnvironmentalLog?
    @State private var isBlinking = false
    @State private var isError = false
    
    // Timer to fetch data every 5 seconds
    let timer = Timer.publish(every: 5.0, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Header
            HStack {
                Circle()
                    .fill(isError ? AppTheme.warmCoral : AppTheme.softGreen)
                    .frame(width: 8, height: 8)
                    .opacity(isBlinking ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.8).repeatForever(), value: isBlinking)
                
                Text("HARDWARE SENSOR DATA")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isError ? AppTheme.warmCoral : AppTheme.primaryBlue)
                    .tracking(1.2)
                
                Spacer()
                
                Image(systemName: "sensor.tag.radiowaves.forward")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            
            if let reading = reading {
                // Data Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    sensorMetricCard(title: "Ambient Temp", value: String(format: "%.1f°", reading.temperature), icon: "thermometer", color: AppTheme.goldenAmber)
                    sensorMetricCard(title: "Humidity", value: String(format: "%.0f%%", reading.humidity), icon: "humidity", color: AppTheme.primaryBlue)
                    sensorMetricCard(title: "Air Quality", value: String(format: "%.0f", reading.bsecIaq ?? reading.gasResistance), icon: "aqi.medium", color: AppTheme.calmTeal)
                }
                
                // Timestamp
                HStack {
                    Spacer()
                    Text("Last reading: \(formattedDate(reading.timestamp))")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .padding(.top, 4)
            } else {
                // Loading / No Data State
                HStack {
                    Spacer()
                    if isError {
                        Text("Unable to connect to sensor")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    } else {
                        ProgressView()
                            .tint(AppTheme.primaryBlue)
                        Text("Syncing with hardware...")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding(.leading, 8)
                    }
                    Spacer()
                }
                .frame(height: 60)
            }
        }
        .cardStyle()
        .onAppear {
            isBlinking = true
            Task {
                await fetchLatest()
            }
        }
        .onReceive(timer) { _ in
            Task {
                await fetchLatest()
            }
        }
    }
    
    private func fetchLatest() async {
        do {
            if let latest = try await FirebaseManager.shared.fetchLatestReading() {
                withAnimation(.spring()) {
                    self.reading = latest
                    self.isError = false
                }
            } else {
                if self.reading == nil {
                    self.isError = true
                }
            }
        } catch {
            if self.reading == nil {
                self.isError = true
            }
        }
    }
    
    private func sensorMetricCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
            
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(AppTheme.darkNavy)
            
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func formattedDate(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }
}

#Preview {
    LiveSensorStreamView()
        .padding()
}
