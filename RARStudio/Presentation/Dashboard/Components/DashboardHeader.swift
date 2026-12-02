import SwiftUI

/// Dashboard title block with the primary import action.
struct DashboardHeader: View {
    let isImporting: Bool
    let onImport: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: RARTheme.Spacing.lg) {
            VStack(alignment: .leading, spacing: RARTheme.Spacing.xs) {
                Text("Welcome to RAR Studio")
                    .font(RARTheme.Typography.screenTitle)
                    .foregroundStyle(RARColor.textPrimary)

                Text("Manage and extract your archives.")
                    .font(RARTheme.Typography.screenSubtitle)
                    .foregroundStyle(RARColor.textSecondary)
            }

            Spacer(minLength: RARTheme.Spacing.md)

            Button(action: onImport) {
                HStack(spacing: RARTheme.Spacing.xs) {
                    if isImporting {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    } else {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .bold))
                    }

                    Text("Import Archives")
                }
            }
            .buttonStyle(GlassButtonStyle(prominence: .primary))
            .disabled(isImporting)
            .accessibilityIdentifier("dashboard.import")
            .padding(.top, 4)
        }
    }
}

#Preview {
    ZStack {
        RARColor.background
        DashboardHeader(isImporting: false) {}
            .padding(28)
    }
    .frame(width: 760, height: 140)
    .preferredColorScheme(.dark)
}
