import SwiftUI
import UIKit
import UserNotifications

@main
final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = UserDefaults.standard.bool(forKey: "widgetPreview") ? UIHostingController(rootView: WidgetPreview()) : WebViewController()
        w.makeKeyAndVisible()
        window = w
        if UserDefaults.standard.bool(forKey: "testNotif") { testNotifications() }
        return true
    }

    /// a tap on the widget opens the prayer times
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        guard url.scheme == "hoxhallaret-app" else { return false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { NotificationCenter.default.post(name: Notification.Name("hxOpenHash"), object: url.host == "kreu" ? "kreu" : "namazi") }
        return true
    }

    /// Automatic screenshots only (launch argument `-testNotif YES`): the same prayer notification the page schedules,
    /// shown a few seconds after start, so the simulator can photograph it. Real users never pass this argument.
    private func testNotifications() {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            NSLog("HXTEST notification permission: \(granted)")
            let items: [(String, String, Double, String)] = [("Akshami 16:16", "Ezani po thërret · Strugë", 6, "akshami"),
                                                     ("Dhikri i mëngjesit", "Pas namazit të sabahut, koha për dhikrin e mëngjesit.", 22, "dhikrm")]
            for (i, it) in items.enumerated() {
                let n = UNMutableNotificationContent(); n.title = it.0; n.body = it.1; n.sound = .default
                if let a = WebViewController.prayerIcon(it.3) { n.attachments = [a] }
                c.add(UNNotificationRequest(identifier: "hxtest-\(i)", content: n,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: it.2, repeats: false)))
            }
        }
    }

    /// Show the prayer notification even while the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    /// Tapped notification: open its page in the app.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let h = (response.notification.request.content.userInfo["hash"] as? String) ?? "namazi"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            NotificationCenter.default.post(name: Notification.Name("hxOpenHash"), object: h)
        }
        completionHandler()
    }
}

/// Automatic screenshots only (launch argument `-widgetPreview YES`): the widget views in their real sizes.
private struct WidgetPreview: View {
    private func st(_ pal: Bool) -> PrayerTable.State {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let d = (-1...2).map { f.string(from: Date().addingTimeInterval(Double($0) * 86400)) + " 06:29 06:59 11:45 13:58 16:18 17:53" }
        let t = PrayerTable(["city": "Strugë", "bg": pal ? "#000000" : "#0E3A5A", "ac": pal ? "#FFFFFF" : "#86BFDF", "d": d,
            "n": ["Sabahu", "Lindja", "Dreka", "Ikindia", "Akshami", "Jacia", "Xhumaja"],
            "to": ["deri në Sabah", "", "deri në Drekë", "deri në Ikindi", "deri në Aksham", "deri në Jaci", "deri në Xhuma"]])
        return t!.state(Date())!
    }
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hx: "#6F8FA6"), Color(hx: "#2B3F4F")], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 22) {
                ForEach([false, true], id: \.self) { p in
                    PrayerMedium(s: st(p), now: Date()).padding(16).frame(width: 364, height: 170).background(PrayerBack()).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).containerShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                HStack(spacing: 24) {
                    PrayerSmall(s: st(false), now: Date()).padding(16).frame(width: 170, height: 170).background(PrayerBack()).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).containerShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    PrayerLock(s: st(false)).foregroundColor(.white).frame(width: 170, height: 76)
                }
                AyahHome(head: "El-Ahzab 33:70", text: "O besimtarë, frikësojuni Allahut dhe thoni vetëm të vërtetën.", next: "Jacia 17:53", small: false).padding(16).frame(width: 364, height: 170).background(PrayerBack()).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).containerShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                AyahLock(head: "El-Ahzab 33:70", text: "O besimtarë, frikësojuni Allahut dhe thoni vetëm të vërtetën.").foregroundColor(.white).frame(width: 170, height: 76)
            }
        }
    }
}
