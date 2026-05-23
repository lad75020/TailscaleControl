import SwiftUI
import AppKit

struct ServeMenuView: View {
    @ObservedObject var viewModel: ServeControlViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            content
            errorMessage
            footer
        }
        .padding(14)
        .onAppear {
            viewModel.refresh()
        }
        .sheet(isPresented: $viewModel.isDeclarationPresented) {
            ServiceDeclarationView(viewModel: viewModel)
                .frame(minWidth: 360)
                .padding()
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Label("Serve", systemImage: "network")
                .font(.headline)
            Spacer()
            Button {
                viewModel.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .help("Refresh Tailscale Serve status")
            .accessibilityLabel("Refresh Tailscale Serve status")

            Button {
                viewModel.showDeclaration()
            } label: {
                Image(systemName: "plus")
            }
            .help("Declare a new service")
            .accessibilityLabel("Declare a new Tailscale Serve service")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.status.refreshState {
        case .loading where viewModel.status.entries.isEmpty:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Loading Serve status")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
        default:
            if viewModel.status.entries.isEmpty {
                ContentUnavailableView(
                    "No Serve Processes",
                    systemImage: "network.slash",
                    description: Text("No Tailscale Serve entries are currently configured.")
                )
                .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(viewModel.status.entries) { entry in
                        ServeRowView(entry: entry, viewModel: viewModel)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var errorMessage: some View {
        if let error = viewModel.status.lastError {
            Label(error.message, systemImage: "exclamationmark.triangle")
                .font(.callout)
                .foregroundStyle(.orange)
                .lineLimit(3)
                .accessibilityLabel("Tailscale Serve error: \(error.message)")
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Divider()
            HStack {
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
                .accessibilityLabel("Quit Tailscale Control")
            }
        }
    }
}

