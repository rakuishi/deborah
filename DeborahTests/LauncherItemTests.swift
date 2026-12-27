import Foundation
import Testing

struct LauncherItemTests {
    private func app(_ name: String, fileName: String? = nil) -> LauncherItem {
        .app(AppEntry(url: URL(filePath: "/Applications/\(fileName ?? name).app"), name: name, fileName: fileName ?? name))
    }

    private func bestMatch(_ query: String, in items: [LauncherItem], scores: [String: Double] = [:]) -> String? {
        LauncherItem.bestMatch(for: query, in: items, score: { scores[$0.name] ?? 0 })?.name
    }

    @Test func prefersExactThenPrefixThenPartialMatch() {
        let items = [app("My Mail"), app("Mail Plus"), app("Mail")]
        // 点数が高くても、一致のしかたの良いほうを選ぶ
        let scores = ["My Mail": 10.0, "Mail Plus": 5]
        #expect(bestMatch("mail", in: items, scores: scores) == "Mail")
        #expect(bestMatch("mai", in: items, scores: scores) == "Mail Plus")
        #expect(bestMatch("my", in: items) == "My Mail")
    }

    @Test func prefersHigherScoreThenShorterName() {
        let items = [app("TextEdit"), app("EiderEditor")]
        #expect(bestMatch("edit", in: items) == "TextEdit")
        #expect(bestMatch("edit", in: items, scores: ["EiderEditor": 1]) == "EiderEditor")
    }

    @Test func matchesFileNameAndFullWidth() {
        let items = [app("システム設定", fileName: "System Settings")]
        #expect(bestMatch("system", in: items) == "システム設定")
        #expect(bestMatch("ｓｙｓｔｅｍ", in: items) == "システム設定")
        #expect(bestMatch("ｓｅｔｔｉｎｇｓ", in: items) == "システム設定")
    }

    @Test func findsSystemCommandByAlias() {
        let items = SystemCommand.allCases.map(LauncherItem.command)
        #expect(LauncherItem.bestMatch(for: "さいきどう", in: items, score: { _ in 0 }) == .command(.restart))
    }

    @Test(arguments: ["", "  ", "zzz"])
    func returnsNilWithoutMatch(query: String) {
        #expect(bestMatch(query, in: [app("Mail")]) == nil)
    }

    @Test(arguments: [
        "https://github.com/",
        "http://localhost:3000/a?b=c#d",
        "HTTPS://example.com",
    ])
    func opensWebURL(text: String) {
        #expect(SearchLauncher.webURL(from: text)?.absoluteString == text)
        #expect(SearchLauncher.webURL(from: " \(text)\n")?.absoluteString == text)
    }

    @Test func opensWebURLWithJapanesePath() {
        #expect(SearchLauncher.webURL(from: "https://example.com/山")?.absoluteString == "https://example.com/%E5%B1%B1")
    }

    @Test(arguments: ["", "github.com", "https://", "https:", "https://example.com とは", "file:///Applications", "mailto:a@example.com"])
    func searchesUnlessWebURL(text: String) {
        #expect(SearchLauncher.webURL(from: text) == nil)
    }

    @Test func encodesPlusInGoogleSearchURL() {
        #expect(SearchLauncher.googleSearchURL(for: "c++ a&b")?.absoluteString == "https://www.google.com/search?q=c%2B%2B%20a%26b")
    }
}

struct LauncherUsageTests {
    private let app = AppEntry(url: URL(filePath: "/Applications/Mail.app"), name: "Mail", fileName: "Mail")
    private let fileURL = FileManager.default.temporaryDirectory.appending(path: "DeborahTests-\(UUID().uuidString)/usage.json")

    @Test func halvesScoreEveryTwoWeeksAndPersists() {
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let now = Date(timeIntervalSinceReferenceDate: 0)
        let usage = LauncherUsage(fileURL: fileURL)
        usage.record(app, now: now)
        usage.record(app, now: now)
        #expect(usage.score(for: .app(app), now: now) == 2)

        let reloaded = LauncherUsage(fileURL: fileURL)
        #expect(reloaded.score(for: .app(app), now: now.addingTimeInterval(14 * 24 * 60 * 60)) == 1)
        #expect(reloaded.score(for: .command(.sleep), now: now) == 0)
    }
}
