import SwiftUI

struct ActivityView: View {
    @EnvironmentObject var paymentManager: PaymentManager
    @EnvironmentObject var rideManager: RideManager

    var body: some View {
        NavigationStack {
            List {
                if let receipt = paymentManager.lastReceipt {
                    Section("Latest Receipt") {
                        ReceiptRow(receipt: receipt)
                    }
                }
                Section("Recent Rides") {
                    if rideManager.state == .completed, let driver = rideManager.matchedDriver, let request = rideManager.request {
                        rideRow(driver: driver, request: request)
                    }
                    ForEach(sampleHistory, id: \.id) { item in
                        HStack {
                            Image(systemName: "bicycle")
                                .foregroundStyle(.mint)
                            VStack(alignment: .leading) {
                                Text(item.destination).font(.subheadline.weight(.semibold))
                                Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(String(format: "$%.2f", item.amount))
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
                Section("Promotions") {
                    Label("First ride free up to $10", systemImage: "gift.fill")
                    Label("Refer a friend, both get $5", systemImage: "person.2.fill")
                }
            }
            .navigationTitle("Activity")
        }
    }

    @ViewBuilder
    private func rideRow(driver: Driver, request: RideRequest) -> some View {
        HStack {
            Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
            VStack(alignment: .leading) {
                Text(request.dropoffName).font(.subheadline.weight(.semibold))
                Text("\(driver.name) • \(request.tier.rawValue)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: "$%.2f", rideManager.estimatedFare(for: request)))
                .font(.subheadline.weight(.semibold))
        }
    }

    private var sampleHistory: [HistoryItem] {
        [
            HistoryItem(destination: "Ferry Building", date: Date().addingTimeInterval(-3600 * 25), amount: 7.85),
            HistoryItem(destination: "Mission Dolores Park", date: Date().addingTimeInterval(-3600 * 50), amount: 4.20),
            HistoryItem(destination: "Golden Gate Park", date: Date().addingTimeInterval(-3600 * 96), amount: 11.50)
        ]
    }
}

struct HistoryItem {
    let id = UUID()
    let destination: String
    let date: Date
    let amount: Double
}

struct ReceiptRow: View {
    let receipt: Receipt

    var body: some View {
        HStack {
            Image(systemName: "doc.text.fill").foregroundStyle(.mint)
            VStack(alignment: .leading) {
                Text(receipt.summary).font(.subheadline.weight(.semibold))
                Text("\(receipt.methodDisplay) • \(receipt.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: "$%.2f", receipt.amount))
                .font(.subheadline.weight(.bold))
        }
    }
}

struct PaymentMethodsView: View {
    @EnvironmentObject var paymentManager: PaymentManager
    @State private var showAddCard = false

    var body: some View {
        NavigationStack {
            List {
                Section("Saved Methods") {
                    ForEach(paymentManager.methods) { method in
                        HStack {
                            Image(systemName: method.type.iconName)
                                .frame(width: 30)
                            VStack(alignment: .leading) {
                                Text(method.displayName).font(.subheadline.weight(.semibold))
                                Text(method.nickname).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if paymentManager.selectedMethodID == method.id {
                                Image(systemName: "checkmark").foregroundStyle(.mint)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { paymentManager.selectMethod(method) }
                    }
                    .onDelete { indexSet in
                        for i in indexSet {
                            let method = paymentManager.methods[i]
                            if method.type != .applePay {
                                paymentManager.removeMethod(method)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Wallet")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddCard = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddCard) {
                AddCardView()
                    .presentationDetents([.medium])
            }
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var userSession: UserSession
    @EnvironmentObject var locationManager: LocationManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.mint)
                        VStack(alignment: .leading) {
                            Text(userSession.displayName).font(.title3.weight(.bold))
                            Text(userSession.email).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Saved Places") {
                    Label(userSession.savedHome, systemImage: "house.fill")
                    Label(userSession.savedWork, systemImage: "briefcase.fill")
                }
                Section("Settings") {
                    Label("Notifications", systemImage: "bell.fill")
                    Label("Safety", systemImage: "shield.fill")
                    Label("Help", systemImage: "questionmark.circle.fill")
                    HStack {
                        Label("Location", systemImage: "location.fill")
                        Spacer()
                        Text(locationStatus)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Button(role: .destructive) {
                        // Sign out placeholder
                    } label: {
                        Text("Sign Out")
                    }
                }
            }
            .navigationTitle("Profile")
        }
    }

    private var locationStatus: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways: return "Always"
        case .authorizedWhenInUse: return "When in use"
        case .denied: return "Denied"
        case .restricted: return "Restricted"
        case .notDetermined: return "Not set"
        @unknown default: return "Unknown"
        }
    }
}

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @EnvironmentObject var locationManager: LocationManager

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "bicycle.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.mint)
            Text("Welcome to E-Rides")
                .font(.title.weight(.bold))
            Text("We need your location to find nearby e-bikes, calculate distance, and price each ride.")
                .multilineTextAlignment(.center)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            Button {
                locationManager.requestAuthorization()
                isPresented = false
            } label: {
                Text("Enable Location")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.mint)
                    )
                    .foregroundStyle(.black)
            }
            .padding(.horizontal)
            Button("Not now") { isPresented = false }
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
