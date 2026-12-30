import SwiftUI

extension Color {
    init(hx: String) {
        var v: UInt64 = 0; Scanner(string: String(hx.dropFirst())).scanHexInt64(&v)
        self.init(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
    }
}

/// the app's letters: ExtraBold + Light mixed (Poppins has no Macedonian letters, there Montserrat)
func hxFont(_ size: CGFloat, _ bold: Bool, _ text: String = "") -> Font {
    let cy = text.unicodeScalars.contains { $0.value >= 0x400 && $0.value <= 0x4FF }
    return .custom((cy ? "Montserrat-" : "Poppins-") + (bold ? "ExtraBold" : "Light"), fixedSize: size)
}
let hxShine = LinearGradient(colors: [.white, .white, Color(red: 0.75, green: 0.77, blue: 0.80)], startPoint: .top, endPoint: .bottom)
/// "deri në Aksham": the last word strong
func lastBold(_ s: String, _ size: CGFloat) -> Text {
    let i = s.lastIndex(of: " ").map { s.index(after: $0) } ?? s.startIndex
    return Text(String(s[..<i])).font(hxFont(size, false, s)) + Text(String(s[i...])).font(hxFont(size, true, s))
}

private struct Waves: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        for k in 0..<9 {
            let f = CGFloat(k)
            for i in 0...40 {
                let x = CGFloat(i) / 40
                let y = 0.30 + 0.075 * f + sin(x * 5.2 + f * 0.32) * (0.20 - 0.012 * f) + cos(x * 2.1 + f * 0.2) * 0.10
                let q = CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
        }
        return p
    }
}

/// behind every home-screen widget (user 30 Dec 2026): soft black, very light white lines, a thin shine in two corners
struct PrayerBack: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hx: "#34373D"), Color(hx: "#1D1F23"), Color(hx: "#131417")], startPoint: .top, endPoint: .bottom)
            Waves().stroke(Color.white.opacity(0.07), lineWidth: 0.7)
            ContainerRelativeShape().inset(by: 5).stroke(LinearGradient(stops: [.init(color: .white.opacity(0.85), location: 0), .init(color: .clear, location: 0.26), .init(color: .clear, location: 0.74), .init(color: .white.opacity(0.85), location: 1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2)
        }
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
                Image("WidgetLogo").resizable().scaledToFit().frame(width: 86)
                Spacer(minLength: 4)
                Text(s.target, style: .timer).font(hxFont(33, true)).foregroundStyle(hxShine).minimumScaleFactor(0.6).lineLimit(1)
                lastBold(s.to, 14).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Bar(s: s, now: now).padding(.trailing, 14)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(s.city).font(hxFont(11.5, false, s.city)).opacity(0.9).frame(maxWidth: .infinity, alignment: .trailing).lineLimit(1)
                ForEach(0..<3, id: \.self) { r in
                    HStack(spacing: 0) { cell(r * 2); cell(r * 2 + 1) }
                }
            }.frame(maxWidth: .infinity)
        }.foregroundColor(.white)
    }
    private func cell(_ k: Int) -> some View {
        let on = k == s.cur, t = s.times[k]
        return VStack(alignment: .leading, spacing: -1) {
            (Text(String(t.prefix(2))).font(hxFont(16.5, true)) + Text(String(t.dropFirst(2))).font(hxFont(16.5, on))).foregroundStyle(hxShine).lineLimit(1).minimumScaleFactor(0.7)
            Text(s.names[k]).font(hxFont(10, on, s.names[k])).opacity(on ? 1 : 0.85).lineLimit(1).minimumScaleFactor(0.7)
        }.padding(.horizontal, 7).padding(.vertical, 2).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(on ? 0.14 : 0)))
    }
}

/// small: only how much is left
struct PrayerSmall: View {
    let s: PrayerTable.State, now: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image("WidgetLogo").resizable().scaledToFit().frame(width: 78)
            Spacer(minLength: 4)
            Text(s.target, style: .timer).font(hxFont(30, true)).foregroundStyle(hxShine).minimumScaleFactor(0.6).lineLimit(1)
            lastBold(s.to, 13.5).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Bar(s: s, now: now)
            (Text(s.next + " ").font(hxFont(12, false, s.next)) + Text(s.at).font(hxFont(12, true))).padding(.top, 7).lineLimit(1).minimumScaleFactor(0.8)
        }.foregroundColor(.white).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// lock screen (iOS 16+): the phone colours it itself
struct PrayerLock: View {
    let s: PrayerTable.State
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(s.target, style: .timer).font(hxFont(24, true)).minimumScaleFactor(0.6).lineLimit(1)
            (lastBold(s.to, 13) + Text(" " + s.at).font(hxFont(13, false))).lineLimit(1).minimumScaleFactor(0.7)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
