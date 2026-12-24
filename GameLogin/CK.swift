//
//  微信双CK全套方案（修正版）
//  ─────────────────────────────────────────────
//  信用分：App 内扫码授权（qrconnect + middle 回调）
//  游戏时间：手填一次 ck（长期有效，已实测多日可查）
//
//  原因：微信游戏中心页在第三方浏览器没有二维码登录入口，
//       打开直接带空票据调 getmygamelist → 401 白屏。
//       只有信用分 qrconnect 能弹二维码。
//

import UIKit
import WebKit

// MARK: - 共享进程池

enum SharedWebPool {
    static let pool = WKProcessPool()
}

// MARK: - Keychain 持久化

enum AuthKeychain {

    enum Item: String {
        case gameCK     = "wx_game_ck"
        case creditCK   = "wx_credit_ck"
        case creditSnap = "wx_credit_snap"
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

// MARK: - 信用分等级配色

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
        case .bad:         return h("#FF593D")
        case .normal:      return h("#F59805")
        case .fine:        return h("#FFCD18")
        case .good:        return h("#00D084")
        case .excellent:   return h("#0094FE")
        case .outstanding: return h("#7743FF")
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

private func h(_ s: String) -> UIColor {
    var v: UInt32 = 0
    Scanner(string: s.replacingOccurrences(of: "#", with: "")).scanHexInt32(&v)
    return UIColor(red: CGFloat((v >> 16) & 0xff) / 255,
                   green: CGFloat((v >> 8) & 0xff) / 255,
                   blue: CGFloat(v & 0xff) / 255, alpha: 1)
}

// MARK: - 游戏时间查询（手填 ck，长期直查）

enum GameTimeService {

    private static let api = "https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist"

    /// 用存好的 ck 原生拉游戏列表
    static func fetch(completion: @escaping (Result<[String: Any], Error>) -> Void) {
        guard let ck = AuthKeychain.load(.gameCK), !ck.isEmpty else {
            completion(.failure(err("尚未绑定游戏时间 ck")))
            return
        }
        req(url: api, cookie: ck,
            referer: "https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html",
            completion: completion)
    }

    /// 手填 ck 并保存
    static func bindCK(_ ck: String) {
        AuthKeychain.save(ck, for: .gameCK)
    }
}

// MARK: - 信用分查询（扫码授权，过期回退快照）

enum CreditScoreService {

    struct Snapshot: Codable {
        let score: Int
        let level: String
        let savedAt: TimeInterval
    }

    private static let api = "https://gamecredit.qq.com/api/qq/proxy/query_common_credit_detail"

    static func fetch(completion: @escaping (Result<Snapshot, Error>) -> Void) {
        guard let ck = AuthKeychain.load(.creditCK), !ck.isEmpty else {
            completion(fallback() ?? .failure(err("尚未授权信用分")))
            return
        }
        req(url: api, cookie: ck,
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
                    completion(fallback() ?? .failure(err("信用分授权已过期，请重新扫码")))
                }
            case .failure(let e):
                completion(fallback() ?? .failure(e))
            }
        }
    }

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

// MARK: - 通用原生请求

private func req(url: String, cookie: String, referer: String,
                 completion: @escaping (Result<[String: Any], Error>) -> Void) {
    guard let u = URL(string: url) else { return }
    var r = URLRequest(url: u)
    r.httpMethod = "GET"
    r.setValue(cookie, forHTTPHeaderField: "Cookie")
    r.setValue(referer, forHTTPHeaderField: "Referer")
    r.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
    r.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
               forHTTPHeaderField: "User-Agent")
    URLSession.shared.dataTask(with: r) { data, _, e in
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

// MARK: - 信用分扫码授权控制器（App 内弹二维码）

final class CreditAuthViewController: UIViewController {

    var onScoreFetched: ((Int, String) -> Void)?
    var onDismiss: (() -> Void)?

    private var webView: WKWebView!
    private let statusLabel = UILabel()

    private var entryURL: URL {
        let appid = "wxfe1251bd1e58b19e"
        let back = "https://gamecredit.qq.com/static/web/index.html#/creditDetails"
        let cb = "https://gamecredit.qq.com/login-ui/index.html?cPageName=middle&type=WX"
            + "&backUrl=" + pct(back) + "&appId=" + appid
        let u = "https://open.weixin.qq.com/connect/qrconnect?appid=" + appid
            + "&scope=snsapi_login&redirect_uri=" + pct(cb)
            + "&state=x&login_type=jssdk&self_redirect=true&style=black"
        return URL(string: u)!
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        webView.load(URLRequest(url: entryURL))
    }

    private func setupUI() {
        statusLabel.font = .systemFont(ofSize: 14, weight: .medium)
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.text = "请用微信扫一扫，授权信用分查询"
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        let close = UIButton(type: .system)
        close.setTitle("关闭", for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        close.translatesAutoresizingMaskIntoConstraints = false
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        view.addSubview(statusLabel)
        view.addSubview(close)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 100),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -100),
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

    @objc private func closeTapped() {
        onDismiss?()
        dismiss(animated: true)
    }

    private func pct(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(.init(charactersIn: ":/?&="))) ?? s
    }
}

extension CreditAuthViewController: WKNavigationDelegate {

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
        print("信用分页加载完成: \(url)")

        guard url.contains("creditDetails") || url.contains("/static/web/") else { return }

        // 抓到 gamecredit 登录态 Cookie
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            let gc = cookies.filter { $0.domain.contains("gamecredit.qq.com") }
            guard !gc.isEmpty else { return }
            let pairs = gc.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            AuthKeychain.save(pairs, for: .creditCK)

            // 原生查分
            CreditScoreService.fetch { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let snap):
                        self.onScoreFetched?(snap.score, snap.level)
                    case .failure(let e):
                        print("查分失败: \(e.localizedDescription)")
                    }
                    self.dismiss(animated: true)
                }
            }
        }
    }
}

// MARK: - 游戏时间手填 ck 弹窗

final class GameCKInputViewController: UIViewController {

    var onBound: ((String) -> Void)?

    private let textView = UITextView()
    private let hintLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "绑定游戏时间"
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel, target: self, action: #selector(cancelTapped))
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "保存", style: .done, target: self, action: #selector(saveTapped))

        hintLabel.text = """
        如何获取 ck：
        1. 用电脑浏览器打开 game.weixin.qq.com
        2. 微信扫码登录
        3. F12 → Application → Cookies → 复制全部 Cookie 值
        4. 粘贴到下方，保存后即可长期查询
        """
        hintLabel.font = .systemFont(ofSize: 13)
        hintLabel.textColor = .secondaryLabel
        hintLabel.numberOfLines = 0
        hintLabel.translatesAutoresizingMaskIntoConstraints = false

        textView.font = .systemFont(ofSize: 13)
        textView.layer.borderColor = UIColor.systemGray4.cgColor
        textView.layer.borderWidth = 1
        textView.layer.cornerRadius = 8
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        view.addSubview(hintLabel)
        view.addSubview(textView)
        NSLayoutConstraint.activate([
            hintLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            hintLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            hintLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            textView.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 16),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            textView.heightAnchor.constraint(equalToConstant: 160)
        ])

        // 已有 ck 则回显
        textView.text = AuthKeychain.load(.gameCK)
    }

    @objc private func cancelTapped() { dismiss(animated: true) }

    @objc private func saveTapped() {
        let ck = textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ck.isEmpty else { return }
        GameTimeService.bindCK(ck)
        onBound?(ck)
        dismiss(animated: true)
    }
}

// MARK: - 用法
//
// 【信用分】扫码授权：
//   let vc = CreditAuthViewController()
//   vc.modalPresentationStyle = .fullScreen
//   vc.onScoreFetched = { score, level in
//       // score=447, level="一般"
//   }
//   present(vc, animated: true)
//
// 【游戏时间】手填 ck（只需一次）：
//   let vc = UINavigationController(rootViewController: GameCKInputViewController())
//   present(vc, animated: true)
//
// 【之后原生直查】：
//   GameTimeService.fetch { r in
//       if case .success(let j) = r {
//           let list = j["my_game_list"] as? [[String: Any]] ?? []
//       }
//   }
//   CreditScoreService.fetch { r in
//       if case .success(let s) = r {
//           // s.score, s.level
//       }
//   }
