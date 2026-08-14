import SwiftUI

struct KumaShimmerView: View {
    @State private var phase: CGFloat = 0.0
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                    .opacity(0.4)
                
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: .clear, location: 0.25),
                        .init(color: Color.white.opacity(0.12), location: 0.5),
                        .init(color: .clear, location: 0.75)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .scaleEffect(3.0)
                .offset(x: (phase - 1.0) * width, y: 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onAppear {
                withAnimation(
                    .linear(duration: 1.6)
                    .repeatForever(autoreverses: false)
                ) {
                    phase = 2.0
                }
            }
        }
    }
}

struct MicroActivityRing: View {
    @State private var isAnimating = false
    
    var body: some View {
        Circle()
            .trim(from: 0.0, to: 0.75)
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
            .frame(width: 10, height: 10)
            .rotationEffect(Angle(degrees: isAnimating ? 360 : 0))
            .onAppear {
                withAnimation(
                    .linear(duration: 0.8)
                    .repeatForever(autoreverses: false)
                ) {
                    isAnimating = true
                }
            }
    }
}
