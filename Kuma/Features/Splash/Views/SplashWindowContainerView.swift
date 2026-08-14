import SwiftUI

struct SplashWindowContainerView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        SplashView(
            statusText: appStore.splashStatusText,
            errorMessage: appStore.bootstrapError,
            onRetry: {
                Task {
                    await appStore.bootstrap()
                }
            }
        )
        .frame(width: 300, height: 300)
        .task {
            await appStore.bootstrap()
        }
        .onChange(of: appStore.appPhase) { _, phase in
            switch phase {
            case .onboarding:
                openWindow(id: "onboarding")
                dismissWindow(id: "splash")
            case .mainDeck:
                openWindow(id: "main-workspace")
                dismissWindow(id: "splash")
            case .splash:
                break
            }
        }
    }
}
