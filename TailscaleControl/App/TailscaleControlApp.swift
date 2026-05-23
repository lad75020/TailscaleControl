import SwiftUI

@main
struct TailscaleControlApp: App {
    @StateObject private var viewModel = ServeControlViewModel()

    var body: some Scene {
        MenuBarExtra("Tailscale Serve", systemImage: "network") {
            ServeMenuView(viewModel: viewModel)
                .frame(width: 420)
        }
        .menuBarExtraStyle(.window)
    }
}

