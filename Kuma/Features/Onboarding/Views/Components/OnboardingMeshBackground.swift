import SwiftUI

struct OnboardingMeshBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [isAnimating && !reduceMotion ? 0.35 : 0.65, isAnimating && !reduceMotion ? 0.65 : 0.35], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ],
                colors: [
                    // Deep Warm Espresso & Dark Roast
                    Color(red: 0.14, green: 0.09, blue: 0.06),
                    Color(red: 0.22, green: 0.13, blue: 0.08),
                    Color(red: 0.12, green: 0.08, blue: 0.05),
                    
                    // Rich Caramel & Warm Amber Blobs
                    Color(red: 0.20, green: 0.12, blue: 0.07),
                    isAnimating && !reduceMotion
                        ? Color(red: 0.36, green: 0.22, blue: 0.13) // Muted Caramel
                        : Color(red: 0.28, green: 0.17, blue: 0.10), // Warm Amber
                    Color(red: 0.18, green: 0.11, blue: 0.07),
                    
                    // Base Dark Chocolate Tones
                    Color(red: 0.10, green: 0.07, blue: 0.04),
                    Color(red: 0.20, green: 0.13, blue: 0.08),
                    Color(red: 0.12, green: 0.08, blue: 0.05)
                ]
            )
            .ignoresSafeArea()
            .onAppear {
                if !reduceMotion {
                    withAnimation(.easeInOut(duration: 6.5).repeatForever(autoreverses: true)) {
                        isAnimating.toggle()
                    }
                }
            }
            .onDisappear {
                isAnimating = false
            }
            
            // Subtle dark overlay to ensure text contrast
            Color.black.opacity(0.18)
                .ignoresSafeArea()
        }
    }
}
