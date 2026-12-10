import Foundation

/// Reads the public privacy policy URL from Info.plist.
///
/// The policy lives outside the app so it can be updated without shipping a new
/// build, and so App Store Connect can point at the same page. Only HTTPS is
/// accepted: the link is opened in the user's browser and must not silently fall
/// back to plaintext or a placeholder.
public struct PrivacyPolicyConfiguration: Equatable, Sendable {
    public static let infoPlistKey = "GudengPrivacyPolicyURL"
    public static let placeholder = "OWNER"

    public let url: URL?
    public let rawValue: String?

    public init(url: URL?, rawValue: String? = nil) {
        self.url = url
        self.rawValue = rawValue
    }

    public static func resolve(infoDictionary: [String: Any]? = Bundle.main.infoDictionary) -> Self {
        let raw = (infoDictionary?[infoPlistKey] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty, !raw.contains(placeholder) else {
            return PrivacyPolicyConfiguration(url: nil, rawValue: raw)
        }
        guard let url = URL(string: raw), url.scheme?.lowercased() == "https", url.host != nil else {
            return PrivacyPolicyConfiguration(url: nil, rawValue: raw)
        }
        return PrivacyPolicyConfiguration(url: url, rawValue: raw)
    }
}
