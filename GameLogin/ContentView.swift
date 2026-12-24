import SwiftUI
import UIKit
struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Text("微信双CK测试").font(.title.bold())
            Button("信用分扫码") { present(CreditAuthViewController()) }
            Button("游戏手填ck") { present(GameCKInputViewController()) }
            Button("扫码自动获取ck") { present(AutoCKViewController()) }
        }.font(.headline).padding()
    }
    func present(_ vc: UIViewController) {
        vc.modalPresentationStyle = .fullScreen
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController?.present(vc, animated: true)
    }
}
import WebKit
final class AutoCKViewController: UIViewController, WKNavigationDelegate {
    var webView: WKWebView!
    override func viewDidLoad() {
        super.viewDidLoad()
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: view.bounds, configuration: cfg)
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36"
        webView.navigationDelegate = self
        view.addSubview(webView)
        let b = UIButton(type: .system)
        b.setTitle("关闭", for: .normal)
        b.frame = CGRect(x: 16, y: 54, width: 60, height: 36)
        b.backgroundColor = .white; b.layer.cornerRadius = 18
        b.addTarget(self, action: #selector(close), for: .touchUpInside)
        view.addSubview(b)
        webView.load(URLRequest(url: URL(string: "https://open.weixin.qq.com/connect/qrconnect?appid=21000501&scope=snsapi_login&redirect_uri=https%3A%2F%2Fgame.weixin.qq.com%2F&state=ck")!))
    }
    @objc func close() { dismiss(animated: true) }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        w.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cs in
            let wx = cs.filter { $0.domain.contains("weixin.qq.com") }
            guard wx.contains(where: { $0.name == "ck" && !$0.value.isEmpty }) else { return }
            let s = wx.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
            DispatchQueue.main.async {
                UIPasteboard.general.string = s
                let a = UIAlertController(title: "ck已复制", message: "去游戏手填ck粘贴保存", preferredStyle: .alert)
                a.addAction(UIAlertAction(title: "好", style: .default))
                self?.present(a, animated: true)
            }
        }
    }
}
