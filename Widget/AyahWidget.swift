import SwiftUI
import WidgetKit

struct AyahEntry: TimelineEntry { let date: Date; let bg: String; let head: String; let text: String; let next: String? }

struct AyahProvider: TimelineProvider {
    /// the picture in the widget gallery before the app was opened (Hasan Nahi, 33:70)
    static let sample = AyahEntry(date: Date(), bg: "#0E3A5A", head: "El-Ahzab 33:70", text: "O besimtarë, frikësojuni Allahut dhe thoni vetëm të vërtetën.", next: nil)
    private func entry(_ a: AyahScreen, _ t: PrayerTable?, _ d: Date) -> AyahEntry {
        let x = a.at(d); let s = t?.state(d)
        return AyahEntry(date: d, bg: a.bg, head: x[0], text: x[1], next: s.map { "\($0.next) \($0.at)" })
    }
    func placeholder(in context: Context) -> AyahEntry { Self.sample }
    func getSnapshot(in context: Context, completion: @escaping (AyahEntry) -> Void) {
        completion(AyahScreen.load().map { entry($0, PrayerTable.load(), Date()) } ?? Self.sample)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<AyahEntry>) -> Void) {
        let now = Date()
        guard let a = AyahScreen.load() else { completion(Timeline(entries: [AyahEntry(date: now, bg: "#0E3A5A", head: "", text: "Hape aplikacionin një herë", next: nil)], policy: .after(now.addingTimeInterval(3600)))); return }
        let t = PrayerTable.load(), c = a.changes(from: now, count: 24), end = c.last ?? now
        // also at every prayer, so the small line with the next prayer is always right
        let all = Set(c + (t?.changes(from: now, days: 2).filter { $0 < end } ?? [])).sorted().prefix(40)
        completion(Timeline(entries: all.map { entry(a, t, $0) }, policy: .atEnd))
    }
}

struct AyahWidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: AyahEntry
    private var lock: Bool { if #available(iOS 16.0, *) { return family == .accessoryRectangular }; return false }
    @ViewBuilder private var content: some View {
        if lock { AyahLock(head: e.head, text: e.text) } else { AyahHome(head: e.head, text: e.text, next: e.next, small: family == .systemSmall) }
    }
    var body: some View {
        if #available(iOS 17.0, *) { content.containerBackground(for: .widget) { if !lock { PrayerBack(bg: e.bg) } } }
        else if lock { content }
        else { content.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity).background(PrayerBack(bg: e.bg)) }
    }
}

struct AyahWidget: Widget {
    private var families: [WidgetFamily] {
        if #available(iOS 16.0, *) { return [.accessoryRectangular, .systemMedium, .systemSmall] }
        return [.systemMedium, .systemSmall]
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AyahWidget", provider: AyahProvider()) { AyahWidgetView(e: $0).widgetURL(URL(string: "hoxhallaret-app://kreu")) }
            .configurationDisplayName("Ajet ose hadith").description("Një ajet ose hadith i shkurtër, ndërron vetë").supportedFamilies(families)
    }
}

@main
struct HoxhallaretWidgets: WidgetBundle {
    var body: some Widget { PrayerWidget(); AyahWidget() }
}
