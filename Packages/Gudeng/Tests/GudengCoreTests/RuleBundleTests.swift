import Foundation
import Testing
@testable import GudengCore

enum TestPaths {
    static var rulesDirectory: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // GudengCoreTests
            .deletingLastPathComponent()  // Tests
            .deletingLastPathComponent()  // Gudeng
            .deletingLastPathComponent()  // Packages
            .deletingLastPathComponent()  // repository root
            .appendingPathComponent("Rules")
    }
}

@Suite("规则包加载与完整性")
struct RuleBundleTests {
    @Test("仓库内置规则包可通过校验")
    func loadsRepositoryRules() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        #expect(bundle.manifest.bundleVersion == "2026.11.30")
        #expect(bundle.ruleSet.pricing.models.count == 2)
        #expect(bundle.ruleSet.pricing.models.flatMap(\.tiers).count == 6)
        #expect(bundle.ruleSet.calendar.holidays.count == 14)
        #expect(bundle.ruleSet.calendar.coverage.from == Fixture.localDate("2026-01-01"))
        #expect(bundle.ruleSet.calendar.coverage.through == Fixture.localDate("2027-12-31"))
        #expect(
            bundle.ruleSet.calendar.source.url
                == URL(string: "https://www.gov.cn/zhengce/content/202611/content_7085101.htm")
        )
        #expect(
            bundle.ruleSet.pricing.source.url == URL(string: "https://api-docs.deepseek.com/zh-cn/quick_start/pricing/")
        )
        #expect(bundle.ruleSet.reminderPolicy.defaultIntensity == .medium)
    }

    @Test("2027 年日历覆盖跨年、春节与单日假期")
    func supports2027Calendar() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let engine = ClockEngine(rules: bundle.ruleSet)

        let newYearEve = engine.snapshot(at: Fixture.date("2026-12-31T23:30:00+08:00"))
        #expect(newYearEve.dayKind == .weekday)
        #expect(newYearEve.state == .valley)
        #expect(newYearEve.nextChangeAt == Fixture.date("2027-01-04T09:00:00+08:00"))

        let newYear = engine.snapshot(at: Fixture.date("2027-01-01T10:00:00+08:00"))
        #expect(newYear.dayKind == .holiday(name: "元旦"))
        #expect(newYear.state == .valley)
        #expect(newYear.nextChangeAt == Fixture.date("2027-01-04T09:00:00+08:00"))

        let springFestivalEve = engine.snapshot(at: Fixture.date("2027-02-04T18:00:00+08:00"))
        #expect(springFestivalEve.state == .valley)
        #expect(springFestivalEve.nextChangeAt == Fixture.date("2027-02-15T09:00:00+08:00"))

        let springFestival = engine.snapshot(at: Fixture.date("2027-02-05T10:00:00+08:00"))
        #expect(springFestival.dayKind == .holiday(name: "春节"))
        #expect(springFestival.state == .valley)

        let makeupSunday = engine.snapshot(at: Fixture.date("2027-02-14T10:00:00+08:00"))
        #expect(makeupSunday.dayKind == .weekend)
        #expect(makeupSunday.state == .valley)
        #expect(makeupSunday.nextChangeAt == Fixture.date("2027-02-15T09:00:00+08:00"))

        let dragonBoat = engine.snapshot(at: Fixture.date("2027-06-09T10:00:00+08:00"))
        #expect(dragonBoat.dayKind == .holiday(name: "端午节"))
        #expect(dragonBoat.nextChangeAt == Fixture.date("2027-06-10T09:00:00+08:00"))
    }

    @Test("覆盖止于 2027-12-31，之后降级为待确认")
    func expiresAfter2027() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let engine = ClockEngine(rules: bundle.ruleSet)

        let lastDay = engine.snapshot(at: Fixture.date("2027-12-31T18:00:00+08:00"))
        #expect(lastDay.state == .valley)
        #expect(lastDay.nextChangeAt == nil)
        #expect(lastDay.issue == .calendarExpired(through: Fixture.localDate("2027-12-31")))

        let nextYear = engine.snapshot(at: Fixture.date("2028-01-04T10:00:00+08:00"))
        #expect(nextYear.state == nil)
        #expect(nextYear.issue == .calendarExpired(through: Fixture.localDate("2027-12-31")))
    }

    @Test("内置价格快照与官方页面一致")
    func pricesMatchSnapshot() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let flash = try #require(bundle.ruleSet.pricing.models.first { $0.id == "deepseek-flash" })
        let cacheHit = try #require(flash.tiers.first { $0.id == "inputCacheHit" })
        #expect(cacheHit.valley.value == Decimal(string: "0.02"))
        #expect(cacheHit.peak.value == Decimal(string: "0.04"))

        let pro = try #require(bundle.ruleSet.pricing.models.first { $0.id == "deepseek-v4-pro" })
        let output = try #require(pro.tiers.first { $0.id == "output" })
        #expect(output.valley.value == Decimal(string: "13.5"))
        #expect(output.peak.value == Decimal(string: "27"))
    }

    @Test("校验和错误时拒绝整个规则包")
    func rejectsTamperedFile() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        var files = bundle.files
        var pricing = try #require(files[bundle.manifest.files.pricing])
        pricing.append(0x20)
        files[bundle.manifest.files.pricing] = pricing
        let manifestData = try RuleJSON.makeEncoder().encode(bundle.manifest)
        #expect(throws: RuleValidationError.self) {
            _ = try RuleBundleLoader.load(manifestData: manifestData, files: files)
        }
    }

    @Test("缺少文件或包含未声明文件时拒绝")
    func rejectsIncompleteBundles() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let manifestData = try RuleJSON.makeEncoder().encode(bundle.manifest)

        var missing = bundle.files
        missing.removeValue(forKey: bundle.manifest.files.calendar)
        #expect(throws: RuleValidationError.self) {
            _ = try RuleBundleLoader.load(manifestData: manifestData, files: missing)
        }

        var extra = bundle.files
        extra["unexpected.json"] = Data("{}".utf8)
        #expect(throws: RuleValidationError.self) {
            _ = try RuleBundleLoader.load(manifestData: manifestData, files: extra)
        }
    }

    @Test("拒绝路径穿越的文件名")
    func rejectsUnsafeFileNames() throws {
        let bundle = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let unsafeManifest = RuleBundleManifest(
            schemaVersion: 1,
            bundleVersion: "unsafe",
            publishedAt: bundle.manifest.publishedAt,
            effectiveFrom: bundle.manifest.effectiveFrom,
            files: RuleFileNames(pricing: "../pricing.json", calendar: "c.json", reminderPolicy: "p.json"),
            sha256: bundle.manifest.sha256,
            notes: nil
        )
        let data = try RuleJSON.makeEncoder().encode(unsafeManifest)
        #expect(throws: RuleValidationError.self) {
            _ = try RuleBundleLoader.load(manifestData: data, files: ["../pricing.json": Data()])
        }
    }

    @Test("提醒策略边界校验")
    func validatesPolicyBounds() {
        let tooEarly = Fixture.policy(advanceSeconds: [30])
        #expect(!RuleValidator.validate(policy: tooEarly).isEmpty)

        let tooLong = Fixture.policy(repeatInterval: 600, maxRepeats: 60)
        #expect(!RuleValidator.validate(policy: tooLong).isEmpty)

        #expect(RuleValidator.validate(policy: Fixture.policy()).isEmpty)
    }
}

@Suite("远程规则更新")
struct RuleUpdateTests {
    private struct FakeFetcher: RuleDataFetching {
        let payloads: [URL: Data]
        func data(from url: URL) async throws -> Data {
            guard let data = payloads[url] else { throw URLError(.fileDoesNotExist) }
            return data
        }
    }

    private func makeNewerManifest(
        base: VerifiedRuleBundle,
        fileNames: RuleFileNames? = nil,
        publishedAt: Date? = nil
    ) -> RuleBundleManifest {
        RuleBundleManifest(
            schemaVersion: 1,
            bundleVersion: "test-newer",
            publishedAt: publishedAt ?? base.manifest.publishedAt.addingTimeInterval(3600),
            effectiveFrom: base.manifest.effectiveFrom,
            files: fileNames ?? base.manifest.files,
            sha256: base.manifest.sha256,
            notes: nil
        )
    }

    private func payloads(base: VerifiedRuleBundle, manifest: RuleBundleManifest, baseURL: URL) throws -> [URL: Data] {
        var result: [URL: Data] = [
            baseURL.appendingPathComponent("manifest.json"): try RuleJSON.makeEncoder().encode(manifest)
        ]
        for name in manifest.files.all {
            if let data = base.files[name] {
                result[baseURL.appendingPathComponent(name)] = data
            }
        }
        return result
    }

    @Test("发现更新时返回完整校验后的规则包")
    func findsNewerBundle() async throws {
        let base = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let manifest = makeNewerManifest(base: base)
        let baseURL = URL(string: "https://example.com/rules")!
        let fetcher = FakeFetcher(payloads: try payloads(base: base, manifest: manifest, baseURL: baseURL))
        let updater = RemoteRuleUpdater(baseURL: baseURL, fetcher: fetcher)
        let update = try await updater.checkForUpdate(current: base.ruleSet)
        #expect(update?.manifest.bundleVersion == "test-newer")
        #expect((update?.ruleSet.pricing.models.count ?? 0) > 0)
    }

    @Test("相同或更旧的发布时间不触发更新")
    func ignoresSameOrOlderBundle() async throws {
        let base = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let manifest = makeNewerManifest(base: base, publishedAt: base.manifest.publishedAt)
        let baseURL = URL(string: "https://example.com/rules")!
        let fetcher = FakeFetcher(payloads: try payloads(base: base, manifest: manifest, baseURL: baseURL))
        let updater = RemoteRuleUpdater(baseURL: baseURL, fetcher: fetcher)
        let update = try await updater.checkForUpdate(current: base.ruleSet)
        #expect(update == nil)
    }

    @Test("下载内容被篡改时拒绝")
    func rejectsCorruptedDownload() async throws {
        let base = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let manifest = makeNewerManifest(base: base)
        let baseURL = URL(string: "https://example.com/rules")!
        var payloads = try payloads(base: base, manifest: manifest, baseURL: baseURL)
        payloads[baseURL.appendingPathComponent(manifest.files.pricing)] = Data("{}".utf8)
        let updater = RemoteRuleUpdater(baseURL: baseURL, fetcher: FakeFetcher(payloads: payloads))
        await #expect(throws: RuleValidationError.self) {
            _ = try await updater.checkForUpdate(current: base.ruleSet)
        }
    }

    @Test("下载失败时向上抛出，调用方保留旧规则")
    func propagatesDownloadFailure() async throws {
        let base = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let baseURL = URL(string: "https://example.com/rules")!
        let updater = RemoteRuleUpdater(baseURL: baseURL, fetcher: FakeFetcher(payloads: [:]))
        await #expect(throws: URLError.self) {
            _ = try await updater.checkForUpdate(current: base.ruleSet)
        }
    }

    @Test("拒绝未安全声明的远程文件名")
    func rejectsUnsafeRemoteFile() async throws {
        let base = try RuleBundleLoader.load(from: TestPaths.rulesDirectory)
        let names = RuleFileNames(
            pricing: "../pricing.json",
            calendar: base.manifest.files.calendar,
            reminderPolicy: base.manifest.files.reminderPolicy
        )
        let manifest = makeNewerManifest(base: base, fileNames: names)
        let baseURL = URL(string: "https://example.com/rules")!
        let updater = RemoteRuleUpdater(
            baseURL: baseURL,
            fetcher: FakeFetcher(payloads: [
                baseURL.appendingPathComponent("manifest.json"): try RuleJSON.makeEncoder().encode(manifest)
            ])
        )
        await #expect(throws: RuleUpdateError.self) {
            _ = try await updater.checkForUpdate(current: base.ruleSet)
        }
    }

}
