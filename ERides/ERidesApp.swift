import SwiftUI

@main
struct ERidesApp: App {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var rideManager = RideManager()
    @StateObject private var paymentManager = PaymentManager()
    @StateObject private var userSession = UserSession()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(locationManager)
                .environmentObject(rideManager)
                .environmentObject(paymentManager)
                .environmentObject(userSession)
                .preferredColorScheme(.dark)
                .onAppear {
                    locationManager.requestAuthorization()
                }
        }
    }
}
