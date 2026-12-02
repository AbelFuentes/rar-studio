import SwiftUI

/// Compact status pill used by the archive list and the explorer header.
struct InspectionStatusBadge: View {
    let status: ArchiveInspectionStatus

    var body: some View {
        HStack(spacing: 5) {
            if status.isBusy {
                ProgressView()
                    .controlSize(.mini)
                    .tint(tint)
            } else {
                Circle()
                    .fill(tint)
                    .frame(width: 6, height: 6)
            }

            Text(status.title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(isFailure ? tint : RARColor.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background { Capsule().fill(tint.opacity(0.14)) }
        .overlay { Capsule().strokeBorder(tint.opacity(0.3), lineWidth: 1) }
        .help(status.title)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Status: \(status.title)")
    }

    private var isFailure: Bool { status.isFailure }

    private var tint: Color {
        switch status {
        case .notInspected: RARColor.textTertiary
        case .inspecting: RARColor.secondary
        case .inspected: RARColor.success
        case .passwordRequired: RARColor.warning
        case .unsupported: RARColor.textTertiary
        case .failed: RARColor.error
        }
    }
}

#Preview {
    ZStack {
        RARColor.background
        VStack(alignment: .leading, spacing: 8) {
            InspectionStatusBadge(status: .notInspected)
            InspectionStatusBadge(status: .inspecting)
            InspectionStatusBadge(status: .inspected)
            InspectionStatusBadge(status: .passwordRequired)
            InspectionStatusBadge(status: .failed(.toolNotInstalled(searchedPaths: [])))
        }
        .padding(20)
    }
    .frame(width: 360, height: 240)
    .preferredColorScheme(.dark)
}
