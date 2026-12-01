#if os(macOS)
import SwiftUI

/// A Mac signing in: the QR code to scan with the aza app on your phone, until it answers.
struct PhoneSignIn: View {
    let qr: String
    @Environment(Account.self) private var account
    @Environment(\.appInfo) private var app

    var body: some View {
        VStack(spacing: 18) {
            Text("Scan with the aza app")
                .font(.title2.weight(.semibold))
            QRCode(text: qr)
                .frame(width: 220, height: 220)
                .padding(14)
                .background(.white, in: .rect(cornerRadius: 20))
                .accessibilityLabel("QR code to sign in to \(app.name)")
                .accessibilityIdentifier("signIn.qr")
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Waiting for aza").foregroundStyle(.secondary)
            }
            .font(.callout)
            Button("Cancel") { account.cancelSignIn() }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("signIn.cancel")
        }
        .padding(28)
    }
}

/// A QR code, sharp at any size.
#endif
