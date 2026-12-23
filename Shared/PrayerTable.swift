import Foundation

/// The prayer table of the chosen city, sent by the page (namazi.js widgetSend) and shared between the app and the
/// home / lock screen widgets (App Group). Same rules as the Android widget: works for months without internet.
struct PrayerTable {
    static let group = "group.com.hoxhallarettane.app"
    static let key = "widgetTable"
    private static let pray = [0, 2, 3, 4, 5]      // Sabahu, Dreka, Ikindia, Akshami, Jacia (1 = Lindja, not a prayer)

    struct State {
        var city = "", bg = "#0E3A5A", ac = "#86BFDF"
        var times: [String] = [], names: [String] = []
        var cur = -1
        var target = Date(), prev = Date()
        var to = "", at = "", next = ""
    }

    let city: String, bg: String, ac: String, names: [String], to: [String]
    let rows: [String: [String]]

    init?(_ m: [String: Any]) {
        guard let d = m["d"] as? [String], d.count > 1, let n = m["n"] as? [String], n.count > 6, let t = m["to"] as? [String], t.count > 6 else { return nil }
        city = m["city"] as? String ?? ""; bg = m["bg"] as? String ?? "#0E3A5A"; ac = m["ac"] as? String ?? "#86BFDF"; names = n; to = t
        var r: [String: [String]] = [:]
        for l in d { let p = l.split(separator: " ").map(String.init); if p.count == 7 { r[p[0]] = Array(p.dropFirst()) } }
        rows = r
    }

    static func load() -> PrayerTable? {
        guard let d = UserDefaults(suiteName: group)?.data(forKey: key), let m = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
        return PrayerTable(m)
    }
    static func save(_ m: [String: Any]) {
        guard PrayerTable(m) != nil, let d = try? JSONSerialization.data(withJSONObject: m) else { return }
        UserDefaults(suiteName: group)?.set(d, forKey: key)
    }

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }
    private func dayKey(_ d: Date) -> String { let c = cal.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!) }
    private func date(_ d: Date, _ hm: String) -> Date {
        let p = hm.split(separator: ":").compactMap { Int($0) }
        return cal.date(bySettingHour: p.first ?? 0, minute: p.last ?? 0, second: 0, of: d) ?? d
    }

    func state(_ now: Date) -> State? {
        guard let t = rows[dayKey(now)] else { return nil }
        let fri = cal.component(.weekday, from: now) == 6
        let at = t.map { date(now, $0) }
        var s = State(); s.city = city; s.bg = bg; s.ac = ac; s.times = t
        s.names = (0..<6).map { $0 == 2 && fri ? names[6] : names[$0] }
        s.cur = at.lastIndex { $0 <= now } ?? -1
        let tomorrow = cal.date(byAdding: .day, value: 1, to: now)!, yesterday = cal.date(byAdding: .day, value: -1, to: now)!
        if let i = Self.pray.first(where: { at[$0] > now }) { s.target = at[i]; s.to = i == 2 && fri ? to[6] : to[i]; s.at = t[i]; s.next = s.names[i] }
        else { let r = rows[dayKey(tomorrow)] ?? t; s.target = date(tomorrow, r[0]); s.to = to[0]; s.at = r[0]; s.next = names[0] }
        if let l = Self.pray.last(where: { at[$0] <= now }) { s.prev = at[l] }
        else if let y = rows[dayKey(yesterday)] { s.prev = date(yesterday, y[5]) } else { s.prev = at[0].addingTimeInterval(-36000) }
        return s
    }

    /// every moment in the next days when the widget must change (all six times + midnight)
    func changes(from now: Date, days: Int) -> [Date] {
        var out = [now]
        for i in 0..<days {
            let d = cal.date(byAdding: .day, value: i, to: now)!
            if i > 0 { out.append(cal.startOfDay(for: d)) }
            for t in rows[dayKey(d)] ?? [] { let x = date(d, t); if x > now { out.append(x) } }
        }
        return out.sorted()
    }
}
