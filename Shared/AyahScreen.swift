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

/// Light text with the key words ExtraBold (names of Allah and of the Prophet, and the longest word)
func ayahText(_ s: String, _ size: CGFloat) -> Text {
    let w = s.components(separatedBy: " "); let long = w.max { $0.count < $1.count } ?? ""
    let key = ["Allah", "Zot", "Muhamed", "Pejgamber", "Аллах", "Господар", "Мухамед"]
    var out = Text("")
    for (i, x) in w.enumerated() {
        let bare = x.trimmingCharacters(in: CharacterSet(charactersIn: "„“\"(«"))
        let b = x == long || key.contains { bare.hasPrefix($0) }
        out = out + Text((i == 0 ? "" : " ") + x).font(hxFont(size, b, s))
    }
    return out
}
private func headText(_ h: String, _ size: CGFloat) -> Text {
    guard let r = h.range(of: " · ") else { return Text(h).font(hxFont(size, true, h)) }
    return Text(String(h[..<r.lowerBound])).font(hxFont(size, true, h)) + Text(String(h[r.lowerBound...])).font(hxFont(size, false, h))
}

/// home screen (small and medium): the source small, the text as big as it fits, the next prayer
struct AyahHome: View {
    let head: String, text: String, next: String?, small: Bool
    var body: some View {
        // user 30 Dec 2026: everything in the middle: the source, the words, the next prayer
        VStack(alignment: .center, spacing: 0) {
            headText(head, small ? 11.5 : 13).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: small ? 7 : 10)
            ayahText(text, small ? 16 : 20).foregroundStyle(hxShine).multilineTextAlignment(.center).environment(\._lineHeightMultiple, 0.84).minimumScaleFactor(0.5).frame(maxWidth: .infinity, alignment: .center)
            Spacer(minLength: small ? 0 : 10)
            if !small, let n = next { lastBold(n, 13).lineLimit(1) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).foregroundColor(.white)
    }
}

/// lock screen (iOS 16+): the phone colours it itself
struct AyahLock: View {
    let head: String, text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            headText(head, 12).lineLimit(1).minimumScaleFactor(0.7)
            ayahText(text, 14).lineLimit(4).minimumScaleFactor(0.62)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
