import SwiftUI

struct RootView: View {
    @EnvironmentObject var locationManager: LocationManager
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Ride", systemImage: "bicycle")
                }
                .tag(0)

            ActivityView()
                .tabItem {
                    Label("Activity", systemImage: "clock.arrow.circlepath")
                }
                .tag(1)

            PaymentMethodsView()
                .tabItem {
                    Label("Wallet", systemImage: "creditcard.fill")
                }
                .tag(2)

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
                .tag(3)
        }
        .tint(.mint)
        .overlay(alignment: .top) {
            if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
                LocationDeniedBanner()
                    .padding(.horizontal)
                    .padding(.top, 6)
            }
        }
    }
}

struct LocationDeniedBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "location.slash.fill")
                .foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 2) {
                Text("Location is off")
                    .font(.subheadline.weight(.semibold))
                Text("Enable Location in Settings to request rides.")
                    .font(.caption)
                    .opacity(0.9)
            }
            Spacer()
            Button("Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.white)
            .foregroundColor(.red)
        }
        .foregroundStyle(.white)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.red.opacity(0.92))
        )
    }
}
