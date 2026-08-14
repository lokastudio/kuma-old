import SwiftUI

struct SplashView: View {
    let statusText: String
    let errorMessage: String?
    let onRetry: (() -> Void)?
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false
    private let appIconImage: NSImage = NSApplication.shared.applicationIconImage
    
    init(statusText: String, errorMessage: String? = nil, onRetry: (() -> Void)? = nil) {
        self.statusText = statusText
        self.errorMessage = errorMessage
        self.onRetry = onRetry
    }
    
    var body: some View {
        ZStack {
            // Layer 0: System Material Background
            Rectangle()
                .fill(.ultraThickMaterial)
                .ignoresSafeArea()
            
            // Layer 1: Content
            VStack(spacing: KumaSpacing.sm) {
                iconSection
                statusSection
            }
            .padding(.bottom, KumaSpacing.lg)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 300, height: 300)
        .clipShape(RoundedRectangle(cornerRadius: KumaRadius.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KumaRadius.xl, style: .continuous)
                .stroke(Color(NSColor.separatorColor), lineWidth: 0.5)
        )
        .onAppear {
            if !reduceMotion {
                isAnimating = true
            }
        }
    }
    
    private var iconSection: some View {
        ZStack {
            
            // Floating App Icon Anchor
            if errorMessage == nil {
                Image(nsImage: appIconImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 104, height: 104)
                    .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 5)
                    .scaleEffect(isAnimating && !reduceMotion ? 1.03 : 0.97)
                    .offset(y: isAnimating && !reduceMotion ? -3 : 3)
                    .animation(
                        !reduceMotion
                        ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
                        : .default,
                        value: isAnimating
                    )
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .foregroundStyle(
                        AnyShapeStyle(.linearGradient(
                            colors: [.red, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    )
                    .scaleEffect(0.98)
            }
        }
    }
    
    private var statusSection: some View {
        VStack(spacing: KumaSpacing.xs) {
            if let errorMessage {
                VStack(spacing: KumaSpacing.xs) {
                    Text("Initialization Failed")
                        .font(KumaFont.caption)
                        .foregroundColor(.red)
                    
                    Text(errorMessage)
                        .font(KumaFont.caption)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, KumaSpacing.sm)
                    
                    Button(action: { onRetry?() }) {
                        Label("Retry Startup", systemImage: "arrow.clockwise")
                            .font(KumaFont.caption)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                }
                .transition(.scale.combined(with: .opacity))
            } else {
                Text(statusText)
                    .font(KumaFont.heading)
                    .foregroundColor(.primary)
                    .tracking(0.3)
                    .transition(.opacity)
            }
        }
    }
}
