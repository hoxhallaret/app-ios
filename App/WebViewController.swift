import UIKit
import WebKit
import WidgetKit
import CoreLocation
import SafariServices
import AVFoundation
import UserNotifications

/// Shows the bundled Hoxhallarët Tanë site (works offline) and gives it native
/// powers: haptics, share sheet, copy, save to Photos, location and compass for the qibla.
final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate,
                               WKScriptMessageHandler, CLLocationManagerDelegate {
    static let scheme = "hoxhallaret"
    private var web: WKWebView!
    private let location = CLLocationManager()
    private var wantsFix = false
    private var lightTheme = false
    private let darkBg = UIColor(red: 0.075, green: 0.059, blue: 0.043, alpha: 1)   // #130f0b
    private let lightBg = UIColor(red: 0.965, green: 0.937, blue: 0.910, alpha: 1)  // #f6efe8

    // The site keeps a dark strip under the status bar in both themes, so the text is always light.
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    /// A tapped notification opens its page (e.g. the evening dhikr reminder opens #dhikri).
    @objc private func openFromNotification(_ n: Notification) {
        guard let h = n.object as? String, h.range(of: "^[a-z0-9-]+$", options: .regularExpression) != nil else { return }
        js("location.hash='\(h)'")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(openFromNotification(_:)), name: Notification.Name("hxOpenHash"), object: nil)
        view.backgroundColor = darkBg
        // the recitation is heard also with the mute switch on and goes on when the screen is off
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)

        let cfg = WKWebViewConfiguration()
        let www = Bundle.main.url(forResource: "www", withExtension: nil)!
        cfg.setURLSchemeHandler(BundleSchemeHandler(root: www), forURLScheme: Self.scheme)
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let uc = WKUserContentController()
        uc.addUserScript(WKUserScript(source: bridgeJS + ";window.HX_EKRAN=1;", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        uc.add(WeakHandler(self), name: "hx")
        cfg.userContentController = uc

        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.isOpaque = false
        web.backgroundColor = darkBg
        web.scrollView.backgroundColor = darkBg
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        location.delegate = self
        location.headingFilter = 1

        // `-startHash kibla` (launch argument) opens a given page; used for App Store screenshots.
        let hash = UserDefaults.standard.string(forKey: "startHash") ?? "kreu"
        // `-startQuery noonb` (launch argument, automatic screenshots only): skip the first-run steps
        let q = UserDefaults.standard.string(forKey: "startQuery").map { "?" + $0 } ?? ""
        web.load(URLRequest(url: URL(string: "\(Self.scheme)://app/index.html\(q)#\(hash)")!))
    }

    /// The prayer's own icon (www/img/notif/<key>.png) as a notification picture. iOS moves the attached file into its
    /// store, so a copy in the temporary folder is attached each time.
    static func prayerIcon(_ key: String) -> UNNotificationAttachment? {
        guard key.range(of: "^[a-z]{3,10}$", options: .regularExpression) != nil,
              let www = Bundle.main.url(forResource: "www", withExtension: nil) else { return nil }
        let src = www.appendingPathComponent("img/notif/\(key).png")
        guard FileManager.default.fileExists(atPath: src.path) else { NSLog("HXTEST icon missing: \(src.path)"); return nil }
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("hx-\(key)-\(UUID().uuidString).png")
        do {
            try FileManager.default.copyItem(at: src, to: tmp)
            let a = try UNNotificationAttachment(identifier: key, url: tmp, options: nil)
            NSLog("HXTEST icon attached: \(key)"); return a
        } catch { NSLog("HXTEST icon error: \(error)"); return nil }
    }

    // MARK: - Links

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, let s = url.scheme?.lowercased() else { return decisionHandler(.allow) }
        if [Self.scheme, "about", "blob", "data"].contains(s) { return decisionHandler(.allow) }
        if action.targetFrame?.isMainFrame == false { return decisionHandler(.allow) }
        openExternal(url)
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { openExternal(url) }
        return nil
    }

    private func openExternal(_ url: URL) {
        let sc = url.scheme?.lowercased() ?? ""
        guard ["http", "https"].contains(sc) else {
            // security: only e-mail and phone links leave the app this way, never other app schemes
            if ["mailto", "tel"].contains(sc) { UIApplication.shared.open(url) }
            return
        }
        // Opens the YouTube / TikTok app when installed, otherwise an in-app Safari page.
        UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { [weak self] opened in
            guard !opened, let self = self else { return }
            let sf = SFSafariViewController(url: url)
            sf.preferredControlTintColor = UIColor(red: 0.37, green: 0.95, blue: 0.75, alpha: 1)
            self.present(sf, animated: true)
        }
    }

    // MARK: - Messages from the page

    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
        // security: only our own page in the main frame may use the bridge (never the YouTube iframe)
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.protocol == Self.scheme else { return }
        guard let m = message.body as? [String: Any], let t = m["t"] as? String else { return }
        switch t {
        case "vib":
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case "copy":
            UIPasteboard.general.string = m["text"] as? String
        case "share":
            var items: [Any] = []
            if let d = m["image"] as? String, let img = image(fromDataURL: d) { items.append(img) }
            if let s = m["text"] as? String, !s.isEmpty { items.append(s) }
            if !items.isEmpty { presentShare(items) }
        case "save":
            if let d = m["image"] as? String, let img = image(fromDataURL: d) {
                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        case "video":
            if let id = m["id"] as? String, let url = URL(string: "https://www.youtube.com/watch?v=\(id)") { openExternal(url) }
        case "geo":
            wantsFix = true
            requestFixIfAllowed()
        case "heading":
            if CLLocationManager.headingAvailable() { location.startUpdatingHeading() }
            else { js("window.__hxNoHeading&&window.__hxNoHeading()") }
        case "notif":
            scheduleNotifications(on: (m["on"] as? Bool) ?? false,
                                  withSound: (m["vib"] as? Bool) ?? true,
                                  items: (m["items"] as? [[String: Any]]) ?? [])
        case "widget":          // the table of the chosen city for the home / lock screen widget
            PrayerTable.save(m); WidgetCenter.shared.reloadAllTimelines()
        case "ekran":           // short ayat / hadith for the lock screen and home screen
            AyahScreen.save(m); WidgetCenter.shared.reloadTimelines(ofKind: "AyahWidget")
        case "awake":           // reading or listening to the Qur'an: the screen does not go dark by itself
            UIApplication.shared.isIdleTimerDisabled = (m["on"] as? Bool) ?? false
        case "theme":
            lightTheme = (m["light"] as? Bool) ?? false
            let bg = lightTheme ? lightBg : darkBg
            view.backgroundColor = bg; web.backgroundColor = bg; web.scrollView.backgroundColor = bg
            setNeedsStatusBarAppearanceUpdate()
        default: break
        }
    }

    // MARK: - Prayer-time notifications (local, scheduled on the phone, work offline)

    /// Replaces all pending prayer notifications. `withSound` = sound + vibration; otherwise a silent banner.
    private func scheduleNotifications(on: Bool, withSound: Bool, items: [[String: Any]]) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { reqs in
            center.removePendingNotificationRequests(withIdentifiers: reqs.map(\.identifier).filter { $0.hasPrefix("namaz-") })
            guard on else { return }
            center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                guard granted else {
                    DispatchQueue.main.async { self.js("window.HX&&window.HX.toast&&window.HX.toast('Lejo njoftimet te Settings → Hoxhallarët Tanë')") }
                    return
                }
                for it in items.prefix(60) {
                    guard let at = it["at"] as? Double, let title = it["title"] as? String else { continue }
                    let c = UNMutableNotificationContent()
                    c.title = title
                    c.body = (it["body"] as? String) ?? ""
                    // user 9 Dec 2026: with sound on, the prayer notification calls the ezan (App/ezan.wav = first 30 s:
                    // iOS plays at most 30 s of a notification sound); other reminders keep the normal sound
                    let ez = ((it["ez"] as? Int) ?? 0) == 1
                    c.sound = withSound ? (ez ? UNNotificationSound(named: UNNotificationSoundName("ezan.wav")) : .default) : nil
                    c.userInfo = ["hash": (it["hash"] as? String) ?? "namazi"]   // page to open when tapped
                    if let ik = it["icon"] as? String, let a = Self.prayerIcon(ik) { c.attachments = [a] }   // our prayer icon (right side)
                    let date = Date(timeIntervalSince1970: at)
                    let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                    let req = UNNotificationRequest(identifier: "namaz-\(Int(at))", content: c,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
                    center.add(req)
                }
            }
        }
    }

    private func presentShare(_ items: [Any]) {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = view
        vc.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 80, width: 1, height: 1)
        present(vc, animated: true)
    }

    private func image(fromDataURL s: String) -> UIImage? {
        guard let comma = s.firstIndex(of: ",") else { return nil }
        guard let data = Data(base64Encoded: String(s[s.index(after: comma)...])) else { return nil }
        return UIImage(data: data)
    }

    private func js(_ code: String) { web.evaluateJavaScript(code, completionHandler: nil) }

    // MARK: - Location + compass (qibla)

    private func requestFixIfAllowed() {
        switch location.authorizationStatus {
        case .notDetermined: location.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: location.requestLocation()
        default: wantsFix = false; js("window.__hxGeoErr&&window.__hxGeoErr()")
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if wantsFix && manager.authorizationStatus != .notDetermined { requestFixIfAllowed() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard wantsFix, let l = locations.last else { return }
        wantsFix = false
        js("window.__hxGeo&&window.__hxGeo(\(l.coordinate.latitude),\(l.coordinate.longitude),\(l.horizontalAccuracy))")
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard wantsFix else { return }
        wantsFix = false
        js("window.__hxGeoErr&&window.__hxGeoErr()")
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        let deg = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        js("window.__hxHeading&&window.__hxHeading(\(deg))")
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}

/// Avoids a retain cycle between WKUserContentController and the view controller.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ t: WKScriptMessageHandler) { target = t }
    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(uc, didReceive: message)
    }
}

/// Serves the bundled `www` folder as hoxhallaret://app/... so fonts, data and storage work offline.
final class BundleSchemeHandler: NSObject, WKURLSchemeHandler {
    private let root: URL
    init(root: URL) { self.root = root.standardizedFileURL }

    private static let types: [String: String] = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8",
        "json": "application/json", "webmanifest": "application/manifest+json", "png": "image/png", "jpg": "image/jpeg",
        "jpeg": "image/jpeg", "webp": "image/webp", "svg": "image/svg+xml", "gif": "image/gif", "ico": "image/x-icon",
        "woff": "font/woff", "woff2": "font/woff2", "ttf": "font/ttf", "otf": "font/otf", "txt": "text/plain; charset=utf-8",
        "xml": "application/xml", "mp3": "audio/mpeg", "m4a": "audio/mp4", "mp4": "video/mp4",
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let file = root.appendingPathComponent(String(path.dropFirst())).standardizedFileURL
        guard file.path.hasPrefix(root.path), let data = try? Data(contentsOf: file) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            task.didFinish()
            return
        }
        let type = Self.types[file.pathExtension.lowercased()] ?? "application/octet-stream"
        let headers = ["Content-Type": type, "Content-Length": "\(data.count)", "Cache-Control": "no-cache"]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
