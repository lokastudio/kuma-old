import SwiftUI

struct FeaturePlaceholderView: View {
    let title: String
    let subtitle: String
    let iconName: String

    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            Image(systemName: iconName)
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Color.secondary.opacity(0.6))

            VStack(spacing: KumaSpacing.xs) {
                Text(title)
                    .font(KumaFont.title)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(KumaFont.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
