import SwiftUI
import WidgetKit

struct PrayerEntry: TimelineEntry { let date: Date; let s: PrayerTable.State? }

struct PrayerProvider: TimelineProvider {
    /// the picture in the widget gallery before the app was opened
    static let sample: PrayerTable.State = {
        var s = PrayerTable.State(); s.city = "Strugë"; s.times = ["06:29", "06:59", "11:45", "13:58", "16:18", "17:53"]
        s.names = ["Sabahu", "Lindja", "Dreka", "Ikindia", "Akshami", "Jacia"]; s.cur = 4; s.to = "deri në Jaci"; s.at = "17:53"; s.next = "Jacia"
        s.target = Date().addingTimeInterval(4569); s.prev = Date().addingTimeInterval(-1200); return s
    }()
    func placeholder(in context: Context) -> PrayerEntry { PrayerEntry(date: Date(), s: Self.sample) }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(PrayerEntry(date: Date(), s: PrayerTable.load()?.state(Date()) ?? (context.isPreview ? Self.sample : nil)))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        guard let t = PrayerTable.load() else { completion(Timeline(entries: [PrayerEntry(date: now, s: nil)], policy: .after(now.addingTimeInterval(3600)))); return }
        completion(Timeline(entries: t.changes(from: now, days: 5).map { PrayerEntry(date: $0, s: t.state($0)) }, policy: .atEnd))
    }
}

struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: PrayerEntry
    private var lock: Bool { if #available(iOS 16.0, *) { return family == .accessoryRectangular || family == .accessoryInline }; return false }
    @ViewBuilder private var content: some View {
        if let s = e.s {
            if #available(iOS 16.0, *), family == .accessoryRectangular { PrayerLock(s: s) }
            else if #available(iOS 16.0, *), family == .accessoryInline { Text("\(s.next) \(s.at)") }
            else if family == .systemMedium { PrayerMedium(s: s, now: e.date) }
            else { PrayerSmall(s: s, now: e.date) }
        } else { Text("Hape aplikacionin një herë").font(.system(size: 14, weight: .semibold)).foregroundColor(.white).multilineTextAlignment(.center) }
    }
    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { if !lock { PrayerBack(bg: e.s?.bg ?? "#0E3A5A") } }
        } else if lock { content }
        else { content.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity).background(PrayerBack(bg: e.s?.bg ?? "#0E3A5A")) }
    }
}

@main
struct PrayerWidget: Widget {
    private var families: [WidgetFamily] {
        if #available(iOS 16.0, *) { return [.systemMedium, .systemSmall, .accessoryRectangular, .accessoryInline] }
        return [.systemMedium, .systemSmall]
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PrayerWidget", provider: PrayerProvider()) { PrayerWidgetView(e: $0).widgetURL(URL(string: "hoxhallaret-app://namazi")) }
            .configurationDisplayName("Kohët e namazit").description("Sa ka mbetur deri në namazin tjetër").supportedFamilies(families)
    }
}
