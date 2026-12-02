import SwiftUI

/// Native password prompt for encrypted archives.
///
/// The entered value only travels to the inspection call and is cleared from
/// this view immediately; it is never logged, stored or shown again.
struct PasswordPromptSheet: View {
    let archiveName: String
    let errorMessage: String?
    let onSubmit: (String) -> Void
    let onCancel: () -> Void

    @State private var password = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: RARTheme.Spacing.md) {
            HStack(spacing: RARTheme.Spacing.sm) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(RARColor.warning)
                    .frame(width: 34, height: 34)
                    .background { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(RARColor.surface) }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Password required")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(RARColor.textPrimary)

                    Text(archiveName)
                        .font(RARTheme.Typography.mono)
                        .foregroundStyle(RARColor.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            Text("This archive is encrypted. The password is passed to lsar for this inspection only — it is never stored, logged or displayed.")
                .font(RARTheme.Typography.caption)
                .foregroundStyle(RARColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            SecureField("Archive password", text: $password)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 13))
                .focused($isFocused)
                .onSubmit(submit)
                .accessibilityIdentifier("password.field")

            if let errorMessage {
                Text(errorMessage)
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.error)
                    .accessibilityIdentifier("password.error")
            }

            HStack {
                Spacer()

                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(GlassButtonStyle())

                Button("Inspect", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(GlassButtonStyle(prominence: .primary))
                    .disabled(password.isEmpty)
                    .accessibilityIdentifier("password.submit")
            }
        }
        .padding(RARTheme.Spacing.lg)
        .frame(width: 420)
        .background(RARColor.backgroundElevated)
        .onAppear { isFocused = true }
    }

    private func submit() {
        guard !password.isEmpty else { return }
        let submitted = password
        password = ""
        onSubmit(submitted)
    }
}

#Preview {
    PasswordPromptSheet(
        archiveName: "photos.rar",
        errorMessage: nil,
        onSubmit: { _ in },
        onCancel: {}
    )
    .preferredColorScheme(.dark)
}
