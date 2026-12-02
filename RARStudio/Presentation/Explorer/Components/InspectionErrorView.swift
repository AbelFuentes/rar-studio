import SwiftUI

/// Actionable error panel for failed or unsupported inspections.
struct InspectionErrorView: View {
    let error: ArchiveInspectionError
    var onRetry: (() -> Void)?
    var onEnterPassword: (() -> Void)?

    var body: some View {
        VStack(spacing: RARTheme.Spacing.sm) {
            Image(systemName: iconName)
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(tint)

            Text(error.userMessage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(RARColor.textSecondary)
                .multilineTextAlignment(.center)

            if let suggestion = error.recoverySuggestion {
                Text(suggestion)
                    .font(RARTheme.Typography.caption)
                    .foregroundStyle(RARColor.textTertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if case let .missingVolumes(names) = error, !names.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(names.prefix(6), id: \.self) { name in
                        Text(name)
                            .font(RARTheme.Typography.mono)
                            .foregroundStyle(RARColor.textSecondary)
                    }
                }
                .padding(8)
                .frame(maxWidth: 380, alignment: .leading)
                .background { RoundedRectangle(cornerRadius: 8, style: .continuous).fill(RARColor.surface) }
            }

            if case .toolNotInstalled = error {
                Text("brew install unar")
                    .font(RARTheme.Typography.mono)
                    .foregroundStyle(RARColor.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background { RoundedRectangle(cornerRadius: 7, style: .continuous).fill(RARColor.surfaceStrong) }
                    .textSelection(.enabled)
            }

            HStack(spacing: RARTheme.Spacing.sm) {
                if let onEnterPassword {
                    Button("Enter Password…", action: onEnterPassword)
                        .buttonStyle(GlassButtonStyle(prominence: .primary))
                }

                if let onRetry {
                    Button("Retry", action: onRetry)
                        .buttonStyle(GlassButtonStyle())
                }
            }
            .padding(.top, RARTheme.Spacing.xs)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(RARTheme.Spacing.md)
        .accessibilityIdentifier("explorer.error")
    }

    private var iconName: String {
        switch error {
        case .toolNotInstalled: "wrench.and.screwdriver"
        case .passwordRequired, .incorrectPassword: "lock.fill"
        case .missingVolumes: "externaldrive.badge.exclamationmark"
        case .permissionDenied: "hand.raised"
        case .invalidArchive, .unsupportedFormat: "doc.questionmark"
        default: "exclamationmark.triangle"
        }
    }

    private var tint: Color {
        switch error {
        case .toolNotInstalled: RARColor.warning
        case .passwordRequired, .incorrectPassword: RARColor.warning
        default: RARColor.error
        }
    }
}

#Preview {
    ZStack {
        RARColor.background
        InspectionErrorView(error: .toolNotInstalled(searchedPaths: ["/opt/homebrew/bin/lsar"]), onRetry: {})
            .frame(width: 520, height: 320)
    }
    .preferredColorScheme(.dark)
}
