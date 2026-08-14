import SwiftUI

struct OnboardingWizardView: View {
    @Environment(AppStore.self) private var appStore
    @State private var viewModel = OnboardingViewModel()
    @State private var isHoveringBack = false
    
    var body: some View {
        ZStack {
            // Layer 0: System Material Background
            Rectangle()
                .fill(.ultraThickMaterial)
                .ignoresSafeArea()
            
            // Layer 1: Layout Content
            VStack(spacing: 0) {
                // Header Bar (Fixed Height 48pt for absolute layout stability)
                HStack(alignment: .center) {
                    // Top Left: Back Icon Button (Icon Only, Step > 0 only)
                    ZStack {
                        if viewModel.currentStep > 0 {
                            Button(action: {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    viewModel.prevStep()
                                }
                            }) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary.opacity(isHoveringBack ? 1.0 : 0.6))
                                    .frame(width: 32, height: 32)
                                    .background(
                                        Circle()
                                            .fill(Color.primary.opacity(isHoveringBack ? 0.12 : 0.0))
                                    )
                            }
                            .buttonStyle(.plain)
                            .onHover { hover in
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    isHoveringBack = hover
                                }
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.85)))
                        }
                    }
                    .frame(width: 44, height: 32, alignment: .leading)
                    
                    Spacer()
                    
                    // Top Center: Neutral Stepper Pills (Fixed Pixel Position)
                    HStack(spacing: 6) {
                        ForEach(0..<viewModel.totalSteps, id: \.self) { index in
                            Capsule()
                                .fill(
                                    index == viewModel.currentStep
                                    ? Color.primary.opacity(0.85)
                                    : Color.primary.opacity(0.2)
                                )
                                .frame(width: index == viewModel.currentStep ? 20 : 7, height: 5)
                                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: viewModel.currentStep)
                        }
                    }
                    
                    Spacer()
                    
                    // Right spacer to perfectly balance header width
                    Color.clear
                        .frame(width: 44, height: 32)
                }
                .frame(height: 48)
                .padding(.horizontal, KumaSpacing.lg)
                .padding(.top, KumaSpacing.md)
                
                // Center Stage Content Area
                ZStack {
                    switch viewModel.currentStep {
                    case 0:
                        WelcomeStepView()
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                    case 1:
                        ServiceEnginesStepView(viewModel: viewModel)
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                    case 2:
                        TunnelingToolsStepView(viewModel: viewModel)
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                    default:
                        ReadyStepView()
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                    }
                }
                .padding(.horizontal, KumaSpacing.xxl)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Footer Navigation (Centered Primary CTA Button)
                VStack {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            if viewModel.currentStep < viewModel.totalSteps - 1 {
                                viewModel.nextStep()
                            } else {
                                appStore.completeOnboarding()
                            }
                        }
                    }) {
                        Text(viewModel.currentStep < viewModel.totalSteps - 1 ? "Continue" : "Get Started")
                            .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: 220)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                                .fill(Color.accentColor)
                                .shadow(color: Color.accentColor.opacity(0.35), radius: 12, x: 0, y: 4)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.bottom, KumaSpacing.xxl)
            }
        }
        .frame(width: 680, height: 540)
        .clipShape(RoundedRectangle(cornerRadius: KumaRadius.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KumaRadius.xl, style: .continuous)
                .stroke(Color(NSColor.separatorColor), lineWidth: 0.5)
        )
        .onAppear {
            KumaSoundManager.shared.playNotificationSound()
        }
    }
}
