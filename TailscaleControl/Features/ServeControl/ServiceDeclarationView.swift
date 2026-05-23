import SwiftUI

struct ServiceDeclarationView: View {
    @ObservedObject var viewModel: ServeControlViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("New Serve Service")
                .font(.headline)

            Picker("Protocol", selection: $viewModel.declaration.commandProtocol) {
                ForEach(ServeCommandProtocol.allCases, id: \.self) { commandProtocol in
                    Text(commandProtocol.displayName).tag(commandProtocol)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Service protocol")

            TextField("Tailscale port", text: $viewModel.declaration.tailscalePortText)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Tailscale-facing port")

            TextField("Local service port", text: $viewModel.declaration.localServicePortText)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Local service port")

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Start") {
                    viewModel.startDeclaration()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
    }
}

