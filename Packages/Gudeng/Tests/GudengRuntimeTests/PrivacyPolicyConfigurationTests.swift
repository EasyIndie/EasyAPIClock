import Foundation
import Testing
import GudengRuntime

@Suite("隐私政策入口配置")
struct PrivacyPolicyConfigurationTests {
    @Test("只接受 HTTPS 地址，缺失、占位符与非 HTTPS 均视为不可用")
    func policyConfiguration() throws {
        let https = PrivacyPolicyConfiguration.resolve(
            infoDictionary: [
                PrivacyPolicyConfiguration.infoPlistKey:
                    "https://easyindie.github.io/EasyAPIClock/privacy.html"
            ])
        #expect(https.url == URL(string: "https://easyindie.github.io/EasyAPIClock/privacy.html"))

        #expect(PrivacyPolicyConfiguration.resolve(infoDictionary: [:]).url == nil)

        let blank = PrivacyPolicyConfiguration.resolve(
            infoDictionary: [PrivacyPolicyConfiguration.infoPlistKey: "   "])
        #expect(blank.url == nil)

        let placeholder = PrivacyPolicyConfiguration.resolve(
            infoDictionary: [
                PrivacyPolicyConfiguration.infoPlistKey: "https://OWNER.github.io/privacy.html"
            ])
        #expect(placeholder.url == nil)

        let insecure = PrivacyPolicyConfiguration.resolve(
            infoDictionary: [
                PrivacyPolicyConfiguration.infoPlistKey: "http://example.com/privacy.html"
            ])
        #expect(insecure.url == nil)

        let notAURL = PrivacyPolicyConfiguration.resolve(
            infoDictionary: [PrivacyPolicyConfiguration.infoPlistKey: "privacy.html"])
        #expect(notAURL.url == nil)
    }
}
