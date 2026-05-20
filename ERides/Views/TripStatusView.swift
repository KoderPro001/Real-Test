import SwiftUI
import MapKit

struct TripStatusOverlay: View {
    @EnvironmentObject var rideManager: RideManager

    var body: some View {
        if rideManager.state != .idle {
            VStack {
                Spacer()
                statusCard
                    .padding(.horizontal)
                    .padding(.bottom, 90)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    @ViewBuilder
    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                statusBadge
                Spacer()
                if rideManager.state == .matched || rideManager.state == .enroute {
                    Button {
                        rideManager.completeRide()
                    } label: {
                        Text("End")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.red))
                            .foregroundStyle(.white)
                    }
                } else {
                    Button {
                        rideManager.cancelRide()
                    } label: {
                        Text("Cancel")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.gray.opacity(0.3)))
                    }
                }
            }
            if let driver = rideManager.matchedDriver {
                driverCard(driver: driver)
            }
            Text(rideManager.statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .shadow(radius: 10)
        )
    }

    private var statusBadge: some View {
        let (text, color) = badgeContent
        return HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.caption.weight(.bold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(color.opacity(0.18)))
        .foregroundStyle(color)
    }

    private var badgeContent: (String, Color) {
        switch rideManager.state {
        case .idle: return ("Idle", .gray)
        case .searching: return ("Searching", .orange)
        case .bidding: return ("Bidding", .yellow)
        case .matched: return ("Driver Matched", .mint)
        case .enroute: return ("Enroute", .blue)
        case .completed: return ("Completed", .green)
        }
    }

    private func driverCard(driver: Driver) -> some View {
        HStack {
            Image(systemName: driver.photoSystemName)
                .font(.largeTitle)
                .foregroundStyle(.mint)
            VStack(alignment: .leading, spacing: 2) {
                Text(driver.name).font(.headline)
                Text("\(driver.bikeModel) • \(driver.plate)")
                    .font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Image(systemName: "star.fill").foregroundStyle(.yellow)
                    Text(String(format: "%.1f", driver.rating))
                        .font(.caption)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(driver.etaMinutes) min").font(.title3.weight(.bold))
                Text("ETA").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}
