import Foundation
import CoreLocation
import SwiftUI

enum RideTier: String, CaseIterable, Identifiable, Codable {
    case basic = "Basic"
    case premium = "Premium"

    var id: String { rawValue }

    var pricePerMile: Double {
        switch self {
        case .basic: return 1.50
        case .premium: return 2.25
        }
    }

    var subtitle: String {
        switch self {
        case .basic: return "Standard e-bike, great range"
        case .premium: return "Top-tier e-bike, padded seat, helmet included"
        }
    }

    var iconName: String {
        switch self {
        case .basic: return "bicycle"
        case .premium: return "bicycle.circle.fill"
        }
    }

    var accent: Color {
        switch self {
        case .basic: return .mint
        case .premium: return .yellow
        }
    }
}

enum SpeedRequest: String, CaseIterable, Identifiable, Codable {
    case slow = "Slow"
    case fast = "Fast"
    case hyper = "Hyper"

    var id: String { rawValue }

    var milesPerHour: Double {
        switch self {
        case .slow: return 15
        case .fast: return 20
        case .hyper: return 25
        }
    }

    var iconName: String {
        switch self {
        case .slow: return "tortoise.fill"
        case .fast: return "hare.fill"
        case .hyper: return "bolt.fill"
        }
    }

    var description: String {
        "\(Int(milesPerHour)) mph"
    }
}

enum PaymentType: String, CaseIterable, Identifiable, Codable {
    case applePay = "Apple Pay"
    case visa = "Visa"
    case mastercard = "Mastercard"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .applePay: return "apple.logo"
        case .visa: return "creditcard.fill"
        case .mastercard: return "creditcard.fill"
        }
    }
}

struct PaymentMethod: Identifiable, Codable, Hashable {
    let id: UUID
    var type: PaymentType
    var last4: String
    var nickname: String

    init(id: UUID = UUID(), type: PaymentType, last4: String, nickname: String) {
        self.id = id
        self.type = type
        self.last4 = last4
        self.nickname = nickname
    }

    var displayName: String {
        switch type {
        case .applePay: return "Apple Pay"
        default: return "\(type.rawValue) •••• \(last4)"
        }
    }
}

struct Driver: Identifiable, Hashable {
    let id: UUID
    var name: String
    var rating: Double
    var bikeModel: String
    var plate: String
    var photoSystemName: String
    var coordinate: CLLocationCoordinate2D
    var etaMinutes: Int

    static func == (lhs: Driver, rhs: Driver) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct Bid: Identifiable {
    let id = UUID()
    let riderName: String
    let pricePerMile: Double
    let timestamp: Date
}

struct RideRequest {
    var pickupName: String
    var dropoffName: String
    var pickup: CLLocationCoordinate2D
    var dropoff: CLLocationCoordinate2D
    var tier: RideTier
    var speed: SpeedRequest
    var bidPricePerMile: Double?

    var effectivePricePerMile: Double {
        bidPricePerMile ?? tier.pricePerMile
    }
}

enum RideState: Equatable {
    case idle
    case searching
    case bidding
    case matched
    case enroute
    case completed
}
