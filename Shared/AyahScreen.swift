import SwiftUI

/// Short ayat / hadith on the phone's own screen (user 30 Dec 2026). The page sends the texts once (namazi.js ekSend); they are shared
/// with the widgets through the App Group, so everything works without internet and without opening the app.
struct AyahScreen {
    static let key = "ekran"
    let bg: String, every: Double, items: [[String]]

    init?(_ m: [String: Any]) {
        guard let i = m["i"] as? [[String]] else { return nil }
        let v = m["v"] as? String == ajeteV          // Arabic only in the letters of our own font
        let ok = i.filter { $0.count >= 2 }.map { v ? $0 : Array($0.prefix(2)) }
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

/// home screen (small and medium). User 30 Dec 2026: only the source and the words, all in the middle, close lines, no prayer times;
/// an ayah has its Arabic (the Mushaf letters of Fonts/HxAjete.ttf) above the translation, a hadith is only Albanian
struct AyahHome: View {
    let head: String, text: String, ar: String, small: Bool
    private func words(_ k: CGFloat) -> some View {
        let s = (small ? 15 : ar.isEmpty ? 21 : 18) * k
        return VStack(spacing: s * 0.35) {
            if !ar.isEmpty { Text(ar).font(.custom("HxAjete", fixedSize: s * 1.5)).environment(\._lineHeightMultiple, 0.9).fixedSize(horizontal: false, vertical: true) }
            ayahText(text, s).foregroundStyle(hxShine).environment(\._lineHeightMultiple, 0.84).fixedSize(horizontal: false, vertical: true)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
    var body: some View {
        VStack(spacing: 0) {
            headText(head, small ? 11.5 : 13).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 5)
            if #available(iOS 16.0, *) {
                ViewThatFits(in: .vertical) { words(1); words(0.92); words(0.85); words(0.78); words(0.71); words(0.64); words(0.57); words(0.5) }
            } else { words(text.count > 90 ? 0.6 : 0.75) }
            Spacer(minLength: 0)
        }.frame(maxWidth: .infinity, maxHeight: .infinity).foregroundColor(.white)
    }
}

/// lock screen (iOS 16+): the phone colours it itself. The place is very small: a short ayah has its Arabic too, a longer one only the translation
struct AyahLock: View {
    let head: String, text: String, ar: String
    var body: some View {
        VStack(spacing: 1) {
            headText(head, 12).lineLimit(1).minimumScaleFactor(0.6)
            if !ar.isEmpty && text.count <= 62 { Text(ar).font(.custom("HxAjete", fixedSize: 17)).lineLimit(1).minimumScaleFactor(0.5) }
            ayahText(text, 14).lineLimit(4).minimumScaleFactor(0.62)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
