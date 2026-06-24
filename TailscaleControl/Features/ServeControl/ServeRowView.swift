import SwiftUI

struct ServeRowView: View {
    let entry: ServeEntry
    @ObservedObject var viewModel: ServeControlViewModel

    var body: some View {
        HStack(spacing: 10) {
            protocolBadge
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    portLabel("TS", value: entry.tailscalePort?.description ?? "-")
                    Text("->")
                        .foregroundStyle(.tertiary)
                    portLabel("Local", value: entry.localServicePort?.description ?? "-")
                }
                if !entry.sourceLine.isEmpty {
                    Text(entry.sourceLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if let issue = entry.validationIssue {
                    Text(issue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                } else if entry.displayState == .off {
                    Text("Disabled — saved for restart")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            actionButtons
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(rowAccessibilityLabel)
    }

    private var protocolBadge: some View {
        Text(entry.reportedProtocol.description)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(.quaternary, in: Capsule())
            .accessibilityLabel("Protocol \(entry.reportedProtocol.description)")
    }

    private func portLabel(_ title: String, value: String) -> some View {
        HStack(spacing: 3) {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .monospacedDigit()
        }
        .font(.callout)
    }

    private var actionButtons: some View {
        HStack(spacing: 6) {
            Button {
                viewModel.start(entry)
            } label: {
                Image(systemName: "play.fill")
            }
            .disabled(!entry.canStart)
            .help("Start service")
            .accessibilityLabel("Start service")

            Button {
                viewModel.stop(entry)
            } label: {
                Image(systemName: "stop.fill")
            }
            .disabled(!entry.canStop)
            .help("Stop service")
            .accessibilityLabel("Stop service")

            Button {
                viewModel.delete(entry)
            } label: {
                Text("❌")
            }
            .disabled(!entry.canDelete)
            .help("Delete saved service")
            .accessibilityLabel("Delete saved service")
        }
        .overlay {
            if isBusy {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel("Service action in progress")
            }
        }
    }

    private var isBusy: Bool {
        switch entry.actionState {
        case .starting, .stopping, .refreshing:
            true
        case .idle, .failed:
            false
        }
    }

    private var rowAccessibilityLabel: String {
        "Protocol \(entry.reportedProtocol.description), Tailscale port \(entry.tailscalePort?.description ?? "missing"), local service port \(entry.localServicePort?.description ?? "missing")"
    }
}

