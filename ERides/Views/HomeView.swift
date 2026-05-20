import SwiftUI
import MapKit
import CoreLocation

struct HomeView: View {
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var rideManager: RideManager

    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
        )
    ))

    @State private var dropoffName: String = ""
    @State private var showRideOptions: Bool = false
    @State private var simulatedDropoff: CLLocationCoordinate2D?
    @State private var dropoffSearchResults: [SuggestedPlace] = []
    @State private var showOnboarding: Bool = false

    var body: some View {
        ZStack(alignment: .bottom) {
            mapLayer
                .ignoresSafeArea(edges: .top)

            VStack(spacing: 0) {
                topBar
                Spacer()
                if rideManager.state == .idle {
                    bottomCard
                }
            }

            TripStatusOverlay()
        }
        .onAppear {
            if locationManager.authorizationStatus == .notDetermined {
                locationManager.requestAuthorization()
                showOnboarding = true
            }
            if let loc = locationManager.currentLocation {
                rideManager.seedNearbyDrivers(around: loc.coordinate)
            }
        }
        .onChange(of: locationManager.currentLocation?.coordinate.latitude) { _, _ in
            if let loc = locationManager.currentLocation, rideManager.nearbyDrivers.allSatisfy({ $0.coordinate.distanceMiles(to: loc.coordinate) > 1.0 }) {
                rideManager.seedNearbyDrivers(around: loc.coordinate)
            }
        }
        .sheet(isPresented: $showRideOptions) {
            if let dropoff = simulatedDropoff {
                RideOptionsView(dropoffName: dropoffName, dropoff: dropoff)
                    .presentationDetents([.fraction(0.85), .large])
                    .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(isPresented: $showOnboarding)
                .presentationDetents([.medium])
        }
    }

    private var mapLayer: some View {
        Map(position: $cameraPosition, interactionModes: [.all]) {
            UserAnnotation()

            ForEach(rideManager.nearbyDrivers) { driver in
                Annotation(driver.name, coordinate: driver.coordinate) {
                    ZStack {
                        Circle()
                            .fill(Color.mint)
                            .frame(width: 36, height: 36)
                            .shadow(radius: 4)
                        Image(systemName: "bicycle")
                            .foregroundColor(.black)
                            .font(.system(size: 18, weight: .bold))
                    }
                }
            }

            if let dropoff = simulatedDropoff {
                Annotation("Dropoff", coordinate: dropoff) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.yellow)
                        .shadow(radius: 4)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("E-Rides")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                Text("Pedal-assist pickup, on demand")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                if let loc = locationManager.currentLocation {
                    cameraPosition = .region(
                        MKCoordinateRegion(
                            center: loc.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
                        )
                    )
                }
            } label: {
                Image(systemName: "location.fill")
                    .font(.system(size: 16, weight: .bold))
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var bottomCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "location.circle.fill")
                    .foregroundStyle(.mint)
                Text(currentPickupName)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("Pickup ETA \(pickupETA) min")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.mint)
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Where are you headed?", text: $dropoffName)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.go)
                    .onChange(of: dropoffName) { _, newValue in
                        updateSuggestions(for: newValue)
                    }
                    .onSubmit { confirmDropoff() }
                if !dropoffName.isEmpty {
                    Button {
                        dropoffName = ""
                        dropoffSearchResults = []
                        simulatedDropoff = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(uiColor: .systemGray6))
            )

            if !dropoffSearchResults.isEmpty {
                VStack(spacing: 0) {
                    ForEach(dropoffSearchResults) { place in
                        Button {
                            selectSuggestion(place)
                        } label: {
                            HStack {
                                Image(systemName: place.systemIcon)
                                    .foregroundStyle(.mint)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(place.name).font(.subheadline.weight(.medium))
                                    Text(place.subtitle).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                        if place.id != dropoffSearchResults.last?.id {
                            Divider()
                        }
                    }
                }
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .systemGray6))
                )
            }

            Button {
                confirmDropoff()
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(canContinue ? Color.mint : Color.gray.opacity(0.4))
                    )
                    .foregroundStyle(canContinue ? .black : .white)
            }
            .disabled(!canContinue)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.18), radius: 12, y: -2)
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var canContinue: Bool {
        !dropoffName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var currentPickupName: String {
        if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            return "Current location"
        } else {
            return "Tap to enable location"
        }
    }

    private var pickupETA: Int {
        rideManager.estimatedPickupMinutes(from: locationManager.currentLocation?.coordinate)
    }

    private func updateSuggestions(for query: String) {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else {
            dropoffSearchResults = []
            return
        }
        let library: [SuggestedPlace] = [
            SuggestedPlace(name: "Ferry Building", subtitle: "1 The Embarcadero", systemIcon: "ferry.fill", offsetMiles: (0.9, 0.3)),
            SuggestedPlace(name: "Mission Dolores Park", subtitle: "Dolores St & 19th", systemIcon: "leaf.fill", offsetMiles: (-0.4, -1.1)),
            SuggestedPlace(name: "Golden Gate Park", subtitle: "501 Stanyan St", systemIcon: "tree.fill", offsetMiles: (-1.8, 0.4)),
            SuggestedPlace(name: "Coit Tower", subtitle: "1 Telegraph Hill Blvd", systemIcon: "mountain.2.fill", offsetMiles: (0.6, 1.0)),
            SuggestedPlace(name: "Salesforce Park", subtitle: "Mission & Beale", systemIcon: "building.2.fill", offsetMiles: (0.4, 0.4)),
            SuggestedPlace(name: "Home", subtitle: "Saved", systemIcon: "house.fill", offsetMiles: (0.2, -0.6)),
            SuggestedPlace(name: "Work", subtitle: "Saved", systemIcon: "briefcase.fill", offsetMiles: (1.3, 0.2))
        ]
        dropoffSearchResults = library.filter { $0.name.lowercased().contains(q) || $0.subtitle.lowercased().contains(q) }
        if dropoffSearchResults.isEmpty {
            dropoffSearchResults = [
                SuggestedPlace(name: query, subtitle: "Use this destination", systemIcon: "mappin.and.ellipse", offsetMiles: (Double.random(in: -1.5...1.5), Double.random(in: -1.5...1.5)))
            ]
        }
    }

    private func selectSuggestion(_ place: SuggestedPlace) {
        dropoffName = place.name
        let base = locationManager.currentLocation?.coordinate ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        let dropoff = CLLocationCoordinate2D(
            latitude: base.latitude + (place.offsetMiles.0 / 69.0),
            longitude: base.longitude + (place.offsetMiles.1 / 54.6)
        )
        simulatedDropoff = dropoff
        dropoffSearchResults = []
        cameraPosition = .region(
            MKCoordinateRegion(
                center: CLLocationCoordinate2D(
                    latitude: (base.latitude + dropoff.latitude) / 2,
                    longitude: (base.longitude + dropoff.longitude) / 2
                ),
                span: MKCoordinateSpan(
                    latitudeDelta: max(0.02, abs(base.latitude - dropoff.latitude) * 2.5),
                    longitudeDelta: max(0.02, abs(base.longitude - dropoff.longitude) * 2.5)
                )
            )
        )
    }

    private func confirmDropoff() {
        if simulatedDropoff == nil {
            if let first = dropoffSearchResults.first {
                selectSuggestion(first)
            } else {
                updateSuggestions(for: dropoffName)
                if let first = dropoffSearchResults.first { selectSuggestion(first) }
            }
        }
        if simulatedDropoff != nil {
            showRideOptions = true
        }
    }
}

struct SuggestedPlace: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let systemIcon: String
    let offsetMiles: (Double, Double)
}
