import SwiftUI

/// Short ayat / hadith on the phone's own screen (user 30 Dec 2026). The page sends the texts once (namazi.js ekSend); they are shared
/// with the widgets through the App Group, so everything works without internet and without opening the app.
struct AyahScreen {
    static let key = "ekran"
    let bg: String, every: Double, items: [[String]]

    init?(_ m: [String: Any]) {
        guard let i = m["i"] as? [[String]] else { return nil }
        let ok = i.filter { $0.count == 2 }
        guard !ok.isEmpty else { return nil }
        items = ok; bg = m["bg"] as? String ?? "#0E3A5A"
        every = min(24, max(1, (m["e"] as? NSNumber)?.doubleValue ?? 3)) * 3600
    }
    static func load() -> AyahScreen? {
        guard let d = UserDefaults(suiteName: PrayerTable.group)?.data(forKey: key), let m = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
        return AyahScreen(m)
    }
    static func save(_ m: [String: Any]) {
        guard AyahScreen(m) != nil, let d = try? JSONSerialization.data(withJSONObject: m) else { return }
        UserDefaults(suiteName: PrayerTable.group)?.set(d, forKey: key)
    }
    private func slot(_ d: Date) -> Int { Int((d.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: d))) / every) }
    func at(_ d: Date) -> [String] { items[slot(d) % items.count] }
    /// now and every moment when the next text comes
    func changes(from now: Date, count: Int) -> [Date] {
        let first = Double(slot(now) + 1) * every - Double(TimeZone.current.secondsFromGMT(for: now))
        return [now] + (0..<count).map { Date(timeIntervalSince1970: first + Double($0) * every + 1) }
    }
}

/// home screen (small and medium): the source small, the text as big as it fits, the next prayer
struct AyahHome: View {
    let head: String, text: String, next: String?, small: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(head).font(.system(size: small ? 11.5 : 13, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if !small, let n = next { Text(n).font(.system(size: 13)).monospacedDigit().lineLimit(1) }
            }.opacity(0.82)
            Spacer(minLength: 6)
            Text(text).font(.system(size: small ? 16 : 20, weight: .medium)).lineSpacing(1.5).minimumScaleFactor(0.55).frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
        }.foregroundColor(.white)
    }
}

/// lock screen (iOS 16+): the phone colours it itself
struct AyahLock: View {
    let head: String, text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(head).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            Text(text).font(.system(size: 14)).lineLimit(4).minimumScaleFactor(0.62)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
