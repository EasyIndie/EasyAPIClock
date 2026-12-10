import SwiftUI
import GudengRuntime

/// Privacy policy entry in the general settings group.
///
/// The policy itself is a public web page, so the link can change without a new
/// build. When the app has no configured URL (forks), the row stays visible but
/// disabled instead of silently disappearing.
struct PrivacyPolicyRow: View {
    private let url = PrivacyPolicyConfiguration.resolve().url

    var body: some View {
        HStack(spacing: 8) {
            if let url {
                Link(destination: url) {
                    HStack(spacing: 8) {
                        Text(ClockText.privacyPolicyTitle).foregroundStyle(Color.accentColor)
                        Spacer(minLength: 8)
                        Text(ClockText.privacyPolicyOpenTitle)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(ClockText.privacyPolicyHint)
                .accessibilityLabel(ClockText.privacyPolicyAccessibilityLabel)
            } else {
                HStack(spacing: 8) {
                    Text(ClockText.privacyPolicyTitle)
                    Spacer(minLength: 8)
                    Text(ClockText.privacyPolicyMissing).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                .foregroundStyle(.secondary)
            }
        }
    }
}
