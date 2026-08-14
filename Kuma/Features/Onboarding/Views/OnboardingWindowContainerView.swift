import SwiftUI

struct OnboardingWindowContainerView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        OnboardingWizardView()
            .frame(width: 680, height: 540)
            .onChange(of: appStore.hasCompletedOnboarding) { _, completed in
                if completed {
                    openWindow(id: "main-workspace")
                    dismissWindow(id: "onboarding")
                }
            }
    }
}
