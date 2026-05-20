# E-Rides

A sleek iOS SwiftUI app for on-demand e-bike pickup — Uber-style, but for pedal-assist e-bikes.

## Features

- **Tier picker** — Basic ($1.50/mi) and Premium ($2.25/mi)
- **Speed Request** — Slow (15 mph), Fast (20 mph), Hyper (25 mph)
- **Live map** — Touch-screen MapKit map with nearby drivers, pickup ETA, and dropoff pin
- **GPS-priced fares** — distance × per-mile rate, calculated from current location to destination
- **Automatic iOS location permission** — `NSLocationWhenInUseUsageDescription` prompt on first launch
- **Bid-per-mile** — riders can outbid each other for the same e-bike when demand is high
- **Payments** — Apple Pay (`PassKit`), Visa, and Mastercard via the in-app checkout sheet
- **No-brainer extras** — driver card with rating/plate, ride history, saved Home/Work, wallet management, promotions, cancel/end ride, dark-mode-first design

## Project layout

```
ERides.xcodeproj/
ERides/
  ERidesApp.swift          # @main entry
  Models/RideModels.swift  # RideTier, SpeedRequest, PaymentType, Driver, Bid, RideRequest, RideState
  Managers/
    LocationManager.swift  # CLLocationManager wrapper + miles helper
    RideManager.swift      # Match, bidding, ETA, fare, distance
    PaymentManager.swift   # Apple Pay (PKPaymentAuthorizationController), card list, receipts
  Views/
    RootView.swift         # TabView shell + denied-location banner
    HomeView.swift         # Map + destination search + bottom sheet
    RideOptionsView.swift  # Tier / speed / bidding / payment confirmation
    BiddingView.swift      # Live per-mile bidding board
    PaymentSheetView.swift # Apple Pay button + Visa/MC list + Add Card
    TripStatusView.swift   # In-progress overlay with driver card
    ActivityView.swift     # History, Wallet, Profile, Onboarding
  Info.plist               # Location, camera, contacts, merchant ID
  Assets.xcassets          # Accent color (mint), AppIcon slot
```

## Requirements

- Xcode 15+
- iOS 17.0 deployment target
- Apple Pay merchant identifier `merchant.com.erides.app` (replace with your own before shipping)

## Run

Open `ERides.xcodeproj` in Xcode, select an iOS 17+ simulator or device, and Run. On first launch the app requests **When In Use** location.
