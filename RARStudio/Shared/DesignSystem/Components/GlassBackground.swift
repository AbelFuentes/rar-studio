import SwiftUI

/// Full-window atmospheric background: deep charcoal with soft violet and blue glows.
struct GlassBackground: View {
    var body: some View {
        ZStack {
            RARColor.background

            LinearGradient(
                colors: [
                    RARColor.primary.opacity(0.20),
                    RARColor.background.opacity(0.0),
                    RARColor.secondary.opacity(0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(RARColor.primary.opacity(0.30))
                .frame(width: 520, height: 520)
                .blur(radius: 140)
                .offset(x: -280, y: -240)

            Circle()
                .fill(RARColor.secondary.opacity(0.22))
                .frame(width: 460, height: 460)
                .blur(radius: 150)
                .offset(x: 320, y: 260)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

#Preview {
    GlassBackground()
        .frame(width: 900, height: 600)
}
