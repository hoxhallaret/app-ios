import SwiftUI

extension Color {
    init(hx: String) {
        var v: UInt64 = 0; Scanner(string: String(hx.dropFirst())).scanHexInt64(&v)
        self.init(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
    }
}

/// what stands behind a home-screen widget: the app's chosen colour, softly darker towards the bottom
struct PrayerBack: View {
    let bg: String
    var body: some View {
        ZStack { Color(hx: bg); LinearGradient(colors: [.white.opacity(0.10), .black.opacity(0.10), .black.opacity(0.50)], startPoint: .top, endPoint: .bottom) }
    }
}

private struct Bar: View {
    let s: PrayerTable.State, now: Date
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.2))
                Capsule().fill(.white).frame(width: g.size.width * min(1, max(0, now.timeIntervalSince(s.prev) / max(1, s.target.timeIntervalSince(s.prev)))))
            }
        }.frame(height: 4)
    }
}

/// medium: countdown + the six times of the day
struct PrayerMedium: View {
    let s: PrayerTable.State, now: Date
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Image("WidgetLogo").resizable().scaledToFit().frame(width: 84)
                Spacer(minLength: 6)
                Text(s.target, style: .timer).font(.system(size: 34, weight: .bold)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
                Text(s.to).font(.system(size: 14)).opacity(0.9).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 6)
                Bar(s: s, now: now).padding(.trailing, 14)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 7) {
                Text(s.city).font(.system(size: 11)).opacity(0.8).frame(maxWidth: .infinity, alignment: .trailing).lineLimit(1)
                ForEach(0..<3, id: \.self) { r in
                    HStack(spacing: 0) { cell(r * 2); cell(r * 2 + 1) }
                }
            }.frame(maxWidth: .infinity)
        }.foregroundColor(.white)
    }
    private func cell(_ k: Int) -> some View {
        let on = k == s.cur, mono = s.ac.uppercased() == "#FFFFFF"
        return VStack(alignment: .leading, spacing: 0) {
            Text(s.times[k]).font(.system(size: 15, weight: .semibold)).monospacedDigit().foregroundColor(on ? Color(hx: s.ac) : .white.opacity(mono ? 0.7 : 1))
            Text(s.names[k]).font(.system(size: 10.5)).foregroundColor(on ? Color(hx: s.ac) : .white.opacity(0.7)).lineLimit(1).minimumScaleFactor(0.7)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// small: only how much is left
struct PrayerSmall: View {
    let s: PrayerTable.State, now: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image("WidgetLogo").resizable().scaledToFit().frame(width: 78)
            Spacer(minLength: 4)
            Text(s.target, style: .timer).font(.system(size: 30, weight: .bold)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
            Text(s.to).font(.system(size: 13.5)).opacity(0.9).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Bar(s: s, now: now)
            Text("\(s.next) \(s.at)").font(.system(size: 12, weight: .semibold)).foregroundColor(Color(hx: s.ac)).padding(.top, 7).lineLimit(1).minimumScaleFactor(0.8)
        }.foregroundColor(.white).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// lock screen (iOS 16+): the phone colours it itself
struct PrayerLock: View {
    let s: PrayerTable.State
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(s.target, style: .timer).font(.system(size: 25, weight: .bold)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
            Text("\(s.to) · \(s.at)").font(.system(size: 13)).lineLimit(1).minimumScaleFactor(0.7)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
