import SwiftUI
import CoreLocation

struct BiddingView: View {
    @EnvironmentObject var rideManager: RideManager
    @EnvironmentObject var locationManager: LocationManager
    @Environment(\.dismiss) var dismiss

    let initialTier: RideTier
    let initialSpeed: SpeedRequest
    let dropoffName: String
    let dropoff: CLLocationCoordinate2D

    @State private var myBid: Double = 0
    @State private var started: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                header

                myBidEditor

                Divider()

                Text("Live bids")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(rideManager.bids) { bid in
                            BidRow(bid: bid, isMine: bid.riderName == "You")
                        }
                    }
                    .padding(.horizontal)
                }

                Button {
                    rideManager.placeRiderBid(myBid)
                    dismiss()
                } label: {
                    Text("Lock my bid at \(String(format: "$%.2f/mi", myBid))")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.mint)
                        )
                        .foregroundStyle(.black)
                }
                .padding()
            }
            .navigationTitle("Live Bidding")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                if !started {
                    started = true
                    myBid = initialTier.pricePerMile
                    let request = RideRequest(
                        pickupName: "Current location",
                        dropoffName: dropoffName,
                        pickup: locationManager.currentLocation?.coordinate ?? CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
                        dropoff: dropoff,
                        tier: initialTier,
                        speed: initialSpeed,
                        bidPricePerMile: nil
                    )
                    rideManager.startBidding(for: request)
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("Highest /mi bid wins")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(format: "Top bid: $%.2f/mi", topBid))
                .font(.title2.weight(.bold))
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.mint.opacity(0.15))
        )
        .padding(.horizontal)
    }

    private var myBidEditor: some View {
        VStack(spacing: 10) {
            Text("Your bid")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                Button {
                    myBid = max(0.50, myBid - 0.25)
                } label: {
                    Image(systemName: "minus.circle.fill").font(.largeTitle).foregroundStyle(.red)
                }
                Text(String(format: "$%.2f/mi", myBid))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Button {
                    myBid += 0.25
                } label: {
                    Image(systemName: "plus.circle.fill").font(.largeTitle).foregroundStyle(.mint)
                }
            }
        }
        .padding(.horizontal)
    }

    private var topBid: Double {
        let bids = rideManager.bids.map { $0.pricePerMile }
        return max((bids.max() ?? initialTier.pricePerMile), myBid)
    }
}

struct BidRow: View {
    let bid: Bid
    let isMine: Bool

    var body: some View {
        HStack {
            Image(systemName: isMine ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
                .foregroundStyle(isMine ? .mint : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(isMine ? "You" : bid.riderName)
                    .font(.subheadline.weight(.semibold))
                Text(bid.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: "$%.2f/mi", bid.pricePerMile))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isMine ? .mint : .primary)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isMine ? Color.mint.opacity(0.18) : Color(uiColor: .secondarySystemBackground))
        )
    }
}
