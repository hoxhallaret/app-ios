import UIKit
import UserNotifications

@main
final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = WebViewController()
        w.makeKeyAndVisible()
        window = w
        if UserDefaults.standard.bool(forKey: "testNotif") { testNotifications() }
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
