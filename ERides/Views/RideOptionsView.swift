import SwiftUI
import CoreLocation

struct RideOptionsView: View {
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var rideManager: RideManager
    @EnvironmentObject var paymentManager: PaymentManager
    @Environment(\.dismiss) var dismiss

    let dropoffName: String
    let dropoff: CLLocationCoordinate2D

    @State private var tier: RideTier = .basic
    @State private var speed: SpeedRequest = .fast
    @State private var biddingEnabled: Bool = false
    @State private var customBid: String = ""
    @State private var showPayment: Bool = false
    @State private var showBidding: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    summaryCard

                    sectionHeader("Tier")
                    tierPicker

                    sectionHeader("Speed Request")
                    speedPicker

                    sectionHeader("Bidding")
                    biddingCard

                    sectionHeader("Payment")
                    paymentCard

                    requestButton
                        .padding(.top, 6)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationTitle("Confirm Ride")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(isPresented: $showPayment) {
                PaymentSheetView(
                    amount: estimatedFare,
                    summary: "E-Rides • \(tier.rawValue) • \(dropoffName)"
                ) { success in
                    showPayment = false
                    if success {
                        startRide()
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showBidding) {
                BiddingView(
                    initialTier: tier,
                    initialSpeed: speed,
                    dropoffName: dropoffName,
                    dropoff: dropoff
                )
            }
        }
    }

    private var pickup: CLLocationCoordinate2D {
        locationManager.currentLocation?.coordinate ??
        CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    }

    private var currentRequest: RideRequest {
        RideRequest(
            pickupName: "Current location",
            dropoffName: dropoffName,
            pickup: pickup,
            dropoff: dropoff,
            tier: tier,
            speed: speed,
            bidPricePerMile: Double(customBid)
        )
    }

    private var estimatedMiles: Double {
        rideManager.distanceMiles(for: currentRequest)
    }

    private var estimatedFare: Double {
        rideManager.estimatedFare(for: currentRequest)
    }

    private var rideMinutes: Int {
        rideManager.estimatedRideMinutes(for: currentRequest)
    }

    private var pickupMinutes: Int {
        rideManager.estimatedPickupMinutes(from: locationManager.currentLocation?.coordinate)
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(.mint)
                VStack(alignment: .leading) {
                    Text("To").font(.caption).foregroundStyle(.secondary)
                    Text(dropoffName).font(.subheadline.weight(.semibold))
                }
                Spacer()
            }

            Divider()

            HStack(spacing: 16) {
                summaryStat(title: "Distance", value: String(format: "%.1f mi", estimatedMiles))
                summaryStat(title: "Ride Time", value: "\(rideMinutes) min")
                summaryStat(title: "Pickup ETA", value: "\(pickupMinutes) min")
                summaryStat(title: "Total", value: String(format: "$%.2f", estimatedFare))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func summaryStat(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.subheadline.weight(.bold))
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.top, 4)
    }

    private var tierPicker: some View {
        VStack(spacing: 10) {
            ForEach(RideTier.allCases) { option in
                Button {
                    tier = option
                } label: {
                    HStack {
                        Image(systemName: option.iconName)
                            .font(.title2)
                            .foregroundStyle(option.accent)
                            .frame(width: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.rawValue).font(.headline)
                            Text(option.subtitle).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(String(format: "$%.2f/mi", option.pricePerMile))
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(tier == option ? option.accent : Color.clear, lineWidth: 2)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(uiColor: .secondarySystemBackground))
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var speedPicker: some View {
        HStack(spacing: 10) {
            ForEach(SpeedRequest.allCases) { option in
                Button {
                    speed = option
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: option.iconName)
                            .font(.title2)
                        Text(option.rawValue).font(.subheadline.weight(.bold))
                        Text(option.description).font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(speed == option ? Color.mint : Color.clear, lineWidth: 2)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(uiColor: .secondarySystemBackground))
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var biddingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $biddingEnabled.animation()) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bid per mile").font(.subheadline.weight(.semibold))
                    Text("If other riders want this bike, the highest per-mile bid wins.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.mint)

            if biddingEnabled {
                HStack {
                    Text("$")
                    TextField(String(format: "%.2f", tier.pricePerMile), text: $customBid)
                        .keyboardType(.decimalPad)
                    Text("/mi").foregroundStyle(.secondary)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .tertiarySystemBackground))
                )

                Button {
                    showBidding = true
                } label: {
                    Label("Open bidding board", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.mint.opacity(0.15))
                        )
                        .foregroundStyle(.mint)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private var paymentCard: some View {
        HStack(spacing: 12) {
            Image(systemName: paymentManager.selectedMethod?.type.iconName ?? "creditcard")
                .font(.title3)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.mint.opacity(0.2)))
            VStack(alignment: .leading) {
                Text(paymentManager.selectedMethod?.displayName ?? "Add payment")
                    .font(.subheadline.weight(.semibold))
                Text("Tap to change")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
        .onTapGesture { showPayment = true }
    }

    private var requestButton: some View {
        Button {
            showPayment = true
        } label: {
            HStack {
                Text("Call E-Ride")
                Spacer()
                Text(String(format: "$%.2f", estimatedFare))
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.mint)
            )
            .foregroundStyle(.black)
        }
    }

    private func startRide() {
        rideManager.startSearch(for: currentRequest)
        dismiss()
    }
}
