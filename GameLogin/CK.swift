//
//  微信双CK全套方案
//  ─────────────────────────────────────────────
//  扫码一次 → 同时抓取：
//  ① 游戏中心时间查询 ck（game.weixin.qq.com，长期有效，可原生直查）
//  ② 信用分登录态 Cookie（gamecredit.qq.com，授权到期需重扫）
//
//  流程：
//  阶段1：打开微信游戏中心页 → 用户扫码登录 → 抓到 weixin.qq.com 的 ck
//  阶段2：自动切到信用分微信扫码（qrconnect + middle 回调）→
//         跳到 #/creditDetails → 原生接口查分 + 存快照
//

import UIKit
import WebKit

// MARK: - 1. 共享进程池（信用分、游戏中心、主 App 共用）

enum SharedWebPool {
    static let pool = WKProcessPool()
}

// MARK: - 2. Keychain 持久化

enum AuthKeychain {

    enum Item: String {
        case gameCK      = "wx_game_ck"       // 游戏中心长期 ck
        case creditCK    = "wx_credit_ck"     // 信用分域 Cookie
        case creditSnap  = "wx_credit_snap"   // 信用分快照 JSON
    }

    @discardableResult
    static func save(_ value: String, for item: Item) -> Bool {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: item.rawValue,
            kSecValueData as String: value.data(using: .utf8)!
        ]
        SecItemDelete(q as CFDictionary)
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }

    static func load(_ item: Item) -> String? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: item.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    static func clear(_ item: Item) {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: item.rawValue
        ]
        SecItemDelete(q as CFDictionary)
    }
}

// MARK: - 3. 信用分等级配色（gamecredit.qq.com 官方 scoreLevels）

enum CreditLevel {
    case bad, normal, fine, good, excellent, outstanding

    var title: String {
        switch self {
        case .bad: return "不良"; case .normal: return "一般"
        case .fine: return "不错"; case .good: return "良好"
        case .excellent: return "优秀"; case .outstanding: return "卓越"
        }
    }

    var color: UIColor {
        switch self {
        case .bad:         return hex("#FF593D")
        case .normal:      return hex("#F59805")
        case .fine:        return hex("#FFCD18")
        case .good:        return hex("#00D084")
        case .excellent:   return hex("#0094FE")
        case .outstanding: return hex("#7743FF")
        }
    }

    static func level(for score: Int) -> CreditLevel {
        switch score {
        case ..<200: return .bad;       case ..<350: return .normal
        case ..<550: return .fine;      case ..<750: return .good
        case ..<950: return .excellent; default:     return .outstanding
        }
    }
}

private func hex(_ s: String) -> UIColor {
    var v: UInt32 = 0
    Scanner(string: s.replacingOccurrences(of: "#", with: "")).scanHexInt32(&v)
    return UIColor(red: CGFloat((v >> 16) & 0xff) / 255,
                   green: CGFloat((v >> 8) & 0xff) / 255,
                   blue: CGFloat(v & 0xff) / 255, alpha: 1)
}

// MARK: - 4. 游戏中心时间查询（长期 ck，原生直查）

enum GameTimeService {

    private static let api = "https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist"

    /// 用存好的 ck 原生拉游戏列表（返回原始 JSON 字典）
    static func fetch(completion: @escaping (Result<[String: Any], Error>) -> Void) {
        guard let ck = AuthKeychain.load(.gameCK), !ck.isEmpty else {
            completion(.failure(err("尚未绑定微信游戏时间")))
            return
        }
        request(url: api, cookie: ck,
                referer: "https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html",
                completion: completion)
    }
}

// MARK: - 5. 信用分查询（登录态 Cookie，过期回退快照）

enum CreditScoreService {

    struct Snapshot: Codable {
        let score: Int
        let level: String
        let savedAt: TimeInterval
    }

    private static let api = "https://gamecredit.qq.com/api/qq/proxy/query_common_credit_detail"

    /// 原生查信用分；失败自动回退到上次快照
    static func fetch(completion: @escaping (Result<Snapshot, Error>) -> Void) {
        guard let ck = AuthKeychain.load(.creditCK), !ck.isEmpty else {
            completion(fallback() ?? .failure(err("尚未授权信用分")))
            return
        }
        request(url: api, cookie: ck,
                referer: "https://gamecredit.qq.com/static/web/index.html") { result in
            switch result {
            case .success(let json):
                if let score = parseScore(from: json) {
                    let snap = Snapshot(score: score,
                                        level: CreditLevel.level(for: score).title,
                                        savedAt: Date().timeIntervalSince1970)
                    if let d = try? JSONEncoder().encode(snap),
                       let s = String(data: d, encoding: .utf8) {
                        AuthKeychain.save(s, for: .creditSnap)
                    }
                    completion(.success(snap))
                } else {
                    // ret != 0 / GsError -6 → 授权过期，回退快照
                    completion(fallback() ?? .failure(err("信用分授权已过期，请重新扫码")))
                }
            case .failure(let e):
                completion(fallback() ?? .failure(e))
            }
        }
    }

    /// 容错解析：兼容 total_score / score / credit_score.total_score
    private static func parseScore(from json: [String: Any]) -> Int? {
        if let ret = json["ret"] as? Int, ret != 0 { return nil }
        func asInt(_ v: Any?) -> Int? {
            if let i = v as? Int { return i }
            if let s = v as? String { return Int(s) }
            return nil
        }
        if let v = asInt(json["total_score"]) { return v }
        if let data = json["data"] as? [String: Any] {
            if let v = asInt(data["total_score"]) { return v }
            if let v = asInt(data["score"]) { return v }
            if let cs = data["credit_score"] as? [String: Any],
               let v = asInt(cs["total_score"]) { return v }
        }
        return nil
    }

    private static func fallback() -> Result<Snapshot, Error>? {
        guard let s = AuthKeychain.load(.creditSnap),
              let d = s.data(using: .utf8),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: d) else { return nil }
        return .success(snap)
    }
}

// MARK: - 6. 通用原生请求（绕开 CORS）

private func request(url: String, cookie: String, referer: String,
                     completion: @escaping (Result<[String: Any], Error>) -> Void) {
    guard let u = URL(string: url) else { return }
    var req = URLRequest(url: u)
    req.httpMethod = "GET"
    req.setValue(cookie, forHTTPHeaderField: "Cookie")
    req.setValue(referer, forHTTPHeaderField: "Referer")
    req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
    req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
                 forHTTPHeaderField: "User-Agent")
    URLSession.shared.dataTask(with: req) { data, _, e in
        if let e = e { completion(.failure(e)); return }
        guard let data = data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            completion(.failure(err("返回不是 JSON，登录态可能失效")))
            return
        }
        completion(.success(json))
    }.resume()
}

private func err(_ msg: String) -> NSError {
    NSError(domain: "WXAuth", code: -1, userInfo: [NSLocalizedDescriptionKey: msg])
}

// MARK: - 7. 双步扫码授权控制器

final class DualAuthViewController: UIViewController {

    enum Stage { case gameCenter, credit, done }

    /// 全部完成：游戏 ck + 信用分快照都到手
    var onFinished: (() -> Void)?
    /// 进度提示（①游戏时间 ②信用分）
    var onStageChanged: ((Stage) -> Void)?

    private var stage: Stage = .gameCenter
    private var webView: WKWebView!
    private let statusLabel = UILabel()

    // 信用分微信扫码入口（appid 为腾讯游戏信用官方）
    private var creditEntryURL: URL {
        let appid = "wxfe1251bd1e58b19e"
        let back = "https://gamecredit.qq.com/static/web/index.html#/creditDetails"
        let cb = "https://gamecredit.qq.com/login-ui/index.html?cPageName=middle&type=WX"
            + "&backUrl=" + pctEncode(back) + "&appId=" + appid
        let u = "https://open.weixin.qq.com/connect/qrconnect?appid=" + appid
            + "&scope=snsapi_login&redirect_uri=" + pctEncode(cb)
            + "&state=x&login_type=jssdk&self_redirect=true&style=black"
        return URL(string: u)!
    }

    private let gameCenterURL = URL(string:
        "https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html")!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        startStage(.gameCenter)
    }

    private func setupUI() {
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        let close = UIButton(type: .system)
        close.setTitle("关闭", for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        close.translatesAutoresizingMaskIntoConstraints = false
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        view.addSubview(statusLabel)
        view.addSubview(close)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 96),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -96),
            close.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            close.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            close.widthAnchor.constraint(equalToConstant: 60),
            close.heightAnchor.constraint(equalToConstant: 36)
        ])

        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.processPool = SharedWebPool.pool
        webView = WKWebView(frame: .zero, configuration: cfg)
        webView.navigationDelegate = self
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148"
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 8),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func startStage(_ s: Stage) {
        stage = s
        onStageChanged?(s)
        switch s {
        case .gameCenter:
            statusLabel.text = "① 请用微信扫码，授权游戏时间查询"
            webView.load(URLRequest(url: gameCenterURL))
        case .credit:
            statusLabel.text = "② 游戏时间已绑定，再扫一次授权信用分"
            webView.load(URLRequest(url: creditEntryURL))
        case .done:
            statusLabel.text = "授权完成"
            onFinished?()
            dismiss(animated: true)
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

// MARK: WKNavigationDelegate

extension DualAuthViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let scheme = navigationAction.request.url?.scheme?.lowercased(),
           scheme == "weixin" || scheme == "wechat" {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let url = webView.url?.absoluteString ?? ""
        print("加载完成: \(url)")

        switch stage {
        case .gameCenter:
            captureGameCKIfNeeded(webView)
        case .credit:
            captureCreditIfNeeded(webView, url: url)
        case .done:
            break
        }
    }

    /// 阶段1：抓到 weixin.qq.com 的 ck 后自动进入阶段2
    private func captureGameCKIfNeeded(_ webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            let wx = cookies.filter { $0.domain.contains("weixin.qq.com") }
            let hasCK = wx.contains { $0.name == "ck" && !$0.value.isEmpty }
            guard hasCK else { return }
            let pairs = wx.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            AuthKeychain.save(pairs, for: .gameCK)
            DispatchQueue.main.async { self.startStage(.credit) }
        }
    }

    /// 阶段2：到达信用分详情页或抓到 gamecredit 登录态 → 原生查分
    private func captureCreditIfNeeded(_ webView: WKWebView, url: String) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            let gc = cookies.filter { $0.domain.contains("gamecredit.qq.com") }
            guard !gc.isEmpty else { return }
            let pairs = gc.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            AuthKeychain.save(pairs, for: .creditCK)

            // 到详情页后原生查一次分验证 + 存快照
            if url.contains("creditDetails") || url.contains("/static/web/") {
                CreditScoreService.fetch { result in
                    if case .success(let snap) = result {
                        print("信用分: \(snap.score) \(snap.level)")
                    }
                    DispatchQueue.main.async { self.startStage(.done) }
                }
            }
        }
    }

    private func pctEncode(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(.init(charactersIn: ":/?&="))) ?? s
    }
}

// MARK: - 8. 用法
//
// 首次绑定（两个码各扫一次）：
//   let vc = DualAuthViewController()
//   vc.modalPresentationStyle = .fullScreen
//   vc.onFinished = { /* 全部完成 */ }
//   present(vc, animated: true)
//
// 之后原生直查（不用再打开页面）：
//   GameTimeService.fetch { r in
//       if case .success(let j) = r {
//           let list = j["my_game_list"] as? [[String: Any]] ?? []
//           // 渲染游戏列表
//       }
//   }
//   CreditScoreService.fetch { r in
//       if case .success(let s) = r {
//           // s.score 分数, s.level 等级；授权过期自动回退上次快照
//       }
//   }
//
// 注意：
// - 游戏 ck 长期有效（已实测多日可查）；失效时重新走阶段1
// - 信用分授权服务端到期，过期自动展示上次快照，需重扫阶段2
// - ck 是账号凭证，只存本机 Keychain，不要上传或外发
