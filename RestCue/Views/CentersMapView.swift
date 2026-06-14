//
//  CentersMapView.swift
//  RestCue
//
//  An interactive map that searches for nearby mental health treatment centers.
//

import SwiftUI
import MapKit
import CoreLocation

// MARK: - Location Manager

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus
    
    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestLocation() {
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        self.location = locations.first
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        self.authorizationStatus = manager.authorizationStatus
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}

// MARK: - Map View

struct CentersMapView: View {
    @StateObject private var locationManager = LocationManager()
    @State private var position: MapCameraPosition = .automatic
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var selectedResult: MKMapItem?
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $position, selection: $selectedResult) {
                if let location = locationManager.location {
                    Annotation("You", coordinate: location.coordinate) {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 15, height: 15)
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    }
                }
                
                ForEach(searchResults, id: \.self) { result in
                    Marker(result.name ?? "Center", coordinate: result.placemark.coordinate)
                        .tint(AppTheme.calmTeal)
                        .tag(result)
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .ignoresSafeArea(edges: .bottom)
            
            // Overlay controls
            VStack {
                if locationManager.authorizationStatus == .notDetermined {
                    requestLocationOverlay
                } else if searchResults.isEmpty && !isSearching {
                    Button {
                        performSearch()
                    } label: {
                        Text("Search Nearby Centers")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding()
                            .background(AppTheme.primaryBlue)
                            .clipShape(Capsule())
                            .shadow(radius: 5)
                    }
                    .padding(.bottom, 24)
                } else if isSearching {
                    ProgressView()
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                        .padding(.bottom, 24)
                }
            }
        }
        .navigationTitle("Treatment Centers")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if locationManager.authorizationStatus == .authorizedWhenInUse {
                locationManager.requestLocation()
            }
        }
        .onChange(of: locationManager.location) { _, newLocation in
            if let newLocation = newLocation, searchResults.isEmpty {
                // Focus camera on user
                position = .region(MKCoordinateRegion(
                    center: newLocation.coordinate,
                    latitudinalMeters: 5000,
                    longitudinalMeters: 5000
                ))
                // Automatically search for centers
                performSearch()
            }
        }
        .sheet(isPresented: Binding(
            get: { selectedResult != nil },
            set: { if !$0 { selectedResult = nil } }
        )) {
            if let result = selectedResult {
                CenterDetailSheet(result: result)
                    .presentationDetents([.height(260)])
            }
        }
    }
    
    private var requestLocationOverlay: some View {
        VStack(spacing: 16) {
            Text("Location Access Required")
                .font(.headline)
            Text("To find the nearest mental health clinics and therapists, we need access to your location.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
            
            Button("Allow Location Access") {
                locationManager.requestLocation()
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primaryBlue)
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 10)
        .padding(32)
    }
    
    // MARK: - Search Logic
    
    private func performSearch() {
        guard let location = locationManager.location else { return }
        isSearching = true
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "mental health clinic therapist hospital"
        request.region = MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: 10000,
            longitudinalMeters: 10000
        )
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            isSearching = false
            guard let response = response else {
                print("Search error: \(String(describing: error))")
                return
            }
            
            self.searchResults = response.mapItems
            
            // Adjust camera to fit results
            if let _ = response.mapItems.first {
                position = .automatic
            }
        }
    }
}

// MARK: - Center Detail Sheet

struct CenterDetailSheet: View {
    let result: MKMapItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(result.name ?? "Treatment Center")
                .font(.title2.bold())
                .foregroundStyle(AppTheme.darkNavy)
            
            if let address = result.placemark.title {
                HStack(alignment: .top) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundStyle(AppTheme.secondaryText)
                    Text(address)
                        .font(.body)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            
            if let phone = result.phoneNumber {
                HStack {
                    Image(systemName: "phone.fill")
                        .foregroundStyle(AppTheme.primaryBlue)
                    Text(phone)
                        .font(.body)
                        .foregroundStyle(AppTheme.primaryBlue)
                }
            }
            
            Spacer()
            
            Button {
                result.openInMaps()
            } label: {
                Text("Open in Apple Maps")
                    .frame(maxWidth: .infinity)
                    .font(.headline)
                    .padding()
                    .background(AppTheme.primaryBlue)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(24)
        .padding(.top, 10)
    }
}

#Preview {
    NavigationStack {
        CentersMapView()
    }
}
