import Foundation
import CoreLocation
import Combine
import SwiftUI

final class RideManager: ObservableObject {
    @Published var state: RideState = .idle
    @Published var request: RideRequest?
    @Published var matchedDriver: Driver?
    @Published var nearbyDrivers: [Driver] = []
    @Published var bids: [Bid] = []
    @Published var statusMessage: String = ""

    private var timers: [Timer] = []

    init() {
        seedNearbyDrivers()
    }

    deinit {
        timers.forEach { $0.invalidate() }
    }

    func seedNearbyDrivers(around center: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)) {
        let names = ["Alex R.", "Sam K.", "Jordan M.", "Riley P.", "Casey D.", "Morgan T."]
        let models = ["VanMoof S5", "Rad Power RadCity", "Specialized Turbo", "Trek Allant+", "Aventon Level"]
        let plates = ["EB-184", "EB-902", "EB-451", "EB-733", "EB-218", "EB-660"]
        nearbyDrivers = (0..<6).map { i in
            let dLat = Double.random(in: -0.012...0.012)
            let dLng = Double.random(in: -0.012...0.012)
            return Driver(
                id: UUID(),
                name: names[i % names.count],
                rating: Double.random(in: 4.5...5.0).rounded(toPlaces: 1),
                bikeModel: models.randomElement() ?? "E-Bike",
                plate: plates[i % plates.count],
                photoSystemName: "person.crop.circle.fill",
                coordinate: CLLocationCoordinate2D(latitude: center.latitude + dLat, longitude: center.longitude + dLng),
                etaMinutes: Int.random(in: 2...9)
            )
        }
    }

    func distanceMiles(for request: RideRequest) -> Double {
        request.pickup.distanceMiles(to: request.dropoff)
    }

    func estimatedFare(for request: RideRequest) -> Double {
        let miles = distanceMiles(for: request)
        return max(2.50, miles * request.effectivePricePerMile)
    }

    func estimatedRideMinutes(for request: RideRequest) -> Int {
        let miles = distanceMiles(for: request)
        let hours = miles / request.speed.milesPerHour
        return max(1, Int((hours * 60).rounded()))
    }

    func estimatedPickupMinutes(from userLocation: CLLocationCoordinate2D?) -> Int {
        guard let user = userLocation else { return 5 }
        let closest = nearbyDrivers
            .map { ($0, $0.coordinate.distanceMiles(to: user)) }
            .min(by: { $0.1 < $1.1 })
        guard let (_, miles) = closest else { return 5 }
        let avgMph = 18.0
        let minutes = (miles / avgMph) * 60
        return max(1, Int(minutes.rounded()))
    }

    func startSearch(for request: RideRequest) {
        self.request = request
        self.state = .searching
        self.statusMessage = "Finding nearby e-bikes…"

        let t = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.matchedDriver = self.nearbyDrivers.randomElement()
            self.state = .matched
            self.statusMessage = "Driver matched! Approaching pickup."
            self.simulateEnroute()
        }
        timers.append(t)
    }

    func startBidding(for request: RideRequest) {
        self.request = request
        self.state = .bidding
        self.bids = []
        self.statusMessage = "Open bidding — riders nearby are bidding per mile."

        let basePrice = request.tier.pricePerMile
        let riders = ["Taylor", "Jamie", "Kai", "Robin", "Sage", "Avery"]
        for i in 0..<5 {
            let t = Timer.scheduledTimer(withTimeInterval: Double(i + 1) * 1.2, repeats: false) { [weak self] _ in
                guard let self = self else { return }
                let bidValue = basePrice + Double.random(in: -0.25...0.75)
                let bid = Bid(
                    riderName: riders.randomElement() ?? "Rider",
                    pricePerMile: (bidValue * 100).rounded() / 100,
                    timestamp: Date()
                )
                self.bids.insert(bid, at: 0)
            }
            timers.append(t)
        }
    }

    func acceptBid(_ bid: Bid) {
        guard var current = request else { return }
        current.bidPricePerMile = bid.pricePerMile
        self.request = current
        startSearch(for: current)
    }

    func placeRiderBid(_ pricePerMile: Double) {
        guard var current = request else { return }
        current.bidPricePerMile = pricePerMile
        self.request = current
        let myBid = Bid(riderName: "You", pricePerMile: pricePerMile, timestamp: Date())
        self.bids.insert(myBid, at: 0)
        startSearch(for: current)
    }

    private func simulateEnroute() {
        let t1 = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.state = .enroute
            self.statusMessage = "Enroute to your destination."
        }
        timers.append(t1)
    }

    func completeRide() {
        state = .completed
        statusMessage = "Ride complete. Thanks for riding with E-Rides!"
    }

    func cancelRide() {
        timers.forEach { $0.invalidate() }
        timers.removeAll()
        state = .idle
        request = nil
        matchedDriver = nil
        bids = []
        statusMessage = ""
    }
}

extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
