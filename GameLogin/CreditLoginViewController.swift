//
//  CreditLoginViewController.swift
//  游戏信用扫码登录（原生 Swift / WKWebView）
//
//  用法：
//    let vc = CreditLoginViewController(platform: .qq)   // 或 .wx
//    vc.modalPresentationStyle = .fullScreen
//    present(vc, animated: true)
//
//  QQ 走 ptlogin 扫码（appid 536014610/daid 231，照 Q币信用分查询.exe），
//  扫码后落 credit.gamesafe.qq.com 信用分详情页；微信走 qrconnect，
//  落 gamecredit.qq.com 信用分详情页。均无需原生捕获 code。
//
//  ⚠️ 关键修复：URL 编码必须用下面的 pctEncode（严格模拟 JS encodeURIComponent），
//  不能用 URLComponents/URLQueryItem —— 后者不会编码 ? & = : / ，会把 redirect_uri 参数截断导致白屏。
//

import UIKit
import WebKit

private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

final class CreditLoginViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {

    enum Platform: String {
        case qq, wx
    }
    // credit=信用分扫码（536014610）；gameCenter=游戏中心单独扫码
    // （549000912 直接落 youxi.gamecenter，97 版四候选 clientkey
    // jump 全码 5 换不到 gc，改直接扫游戏中心自己的码）
    enum Purpose { case credit, gameCenter }

    private let platform: Platform
    private let purpose: Purpose
    private var webView: WKWebView!
    private var closeButton: UIButton?
    private var reportedLogin = false
    private var wxGameFirst = false
    private var wxGameCK: [String: String] = [:]
    private var coverView: UIView?
    // QQ 两段登录：先 ptlogin 扫码落信用分详情页（85 版 graph 扫码的
    // superkey 真机不被 jump 认、同步仍 403 没 gc_p_skey，故换 exe 入口），
    // 再用扫码拿到的 superkey 当 clientkey 走 pt_get_pskey+jump
    // 换 gamecenter 域 p_skey/pt4_token（照 exe 原理，见第二段注释）。
    private var inGameCenterPhase = false
    private var creditCookies: [String: String] = [:]
    private var exchangeDiagnostic: String?
    private var gameCenterTimeout: DispatchWorkItem?
    // QQ 原生二维码（照 exe api.py：xlogin 拿 pt_login_sig、ptqrshow 出图、
    // ptqrlogin 轮询），不用网页。87 版 ptlogin 网页真机乱码白屏出不来码。
    private var qrTask: Task<Void, Never>?
    private var qrImageView: UIImageView?
    private var qrStatusLabel: UILabel?
    private var qrDiagLabel: UILabel?
    // 域名分罐（照 exe requests Session）：同名 Cookie 按域名分开存，
    // p_skey 在 gamesafe/gamecenter/qq.com 各一份不互相覆盖。
    // 90 版按名字一罐、还把全部 Cookie 发给每个域名，jump 回码 5、
    // 查分过期，疑错域 p_skey 干扰 ptlogin。
    struct JarCookie { let name: String; let value: String; let domain: String }
    private var nativeJar: [JarCookie] = []
    private var nativeSteps: [String] = []
    // 96 版：扫码段 ephemeral session/storage/delegate 留给 gc 段复用。
    // 95 版 gc 段新开罐再 jarSeed 播种，真机 pskey/jump 请求
    // Cookie 名=[] 播种没生效（ephemeral storage 播种后 cookies(for:)
    // 读不到），jump 码 5。同一 session 走到底（exe 同一 requests
    // Session），不再播种。
    private var nativeSession: URLSession?
    private var nativeStorage: HTTPCookieStorage?
    private var nativeNoRedirect: NoRedirectDelegate?

    private static func jarNormDomain(_ d: String) -> String {
        d.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
    }
    private static func jarMatches(_ domain: String, host: String) -> Bool {
        host == domain || host.hasSuffix("." + domain)
    }
    private static func jarHeader(_ jar: [JarCookie], url: URL,
                                  extra: [String: String] = [:]) -> String {
        let host = (url.host ?? "").lowercased()
        var byName: [String: String] = [:]
        // 长域名（更具体）后写覆盖短域名，同 requests 域匹配
        for c in jar.filter({ jarMatches($0.domain, host: host) })
            .sorted(by: { $0.domain.count < $1.domain.count }) {
            byName[c.name] = c.value
        }
        for (k, v) in extra { byName[k] = v }
        return byName.map { $0.key + "=" + $0.value }.sorted()
            .joined(separator: "; ")
    }
    // 收 Set-Cookie 进罐，返回名字@域名清单（诊断用，不含值）
    @discardableResult
    private static func jarCollect(_ jar: inout [JarCookie],
                                   response: URLResponse?, url: URL) -> [String] {
        guard let http = response as? HTTPURLResponse else { return [] }
        // allHeaderFields 键大小写不保证、值不保证全 String，
        // 不能整表 cast [String:String]（一处非 String 整表失败全漏）；
        // 只挑 Set-Cookie（大小写不敏感）喂 HTTPCookie
        var fields: [String: String] = [:]
        for (k, v) in http.allHeaderFields {
            if let ks = k as? String, ks.lowercased() == "set-cookie",
               let vs = v as? String { fields["Set-Cookie"] = vs }
        }
        var names: [String] = []
        var parsed = HTTPCookie.cookies(withResponseHeaderFields: fields, for: url)
        if parsed.isEmpty, let raw = fields["Set-Cookie"] {
            // 多条 Set-Cookie 被合并成一条、expires 里又有逗号时
            // HTTPCookie 可能整条解析失败，手动按 ", 名字=" 切开兜底
            let parts = raw.components(separatedBy: ", ").reduce(into: [String]()) { acc, part in
                if part.contains("="), !part.lowercased().hasPrefix("expires"),
                   acc.isEmpty || part.split(separator: "=").first?
                       .allSatisfy({ $0.isLetter || $0.isNumber || "_-".contains($0) }) == true {
                    acc.append(part)
                } else if !acc.isEmpty { acc[acc.count - 1] += ", " + part }
            }
            for part in parts {
                parsed += HTTPCookie.cookies(
                    withResponseHeaderFields: ["Set-Cookie": part], for: url)
            }
        }
        for c in parsed {
            let domain = jarNormDomain(c.domain.isEmpty ? (url.host ?? "") : c.domain)
            if c.value.isEmpty {
                jar.removeAll { $0.name == c.name && $0.domain == domain }
            } else {
                jar.removeAll { $0.name == c.name && $0.domain == domain }
                jar.append(JarCookie(name: c.name, value: c.value, domain: domain))
            }
            names.append((c.name.hasPrefix("ptnick_") ? "ptnick_***" : c.name) + "@" + domain)
        }
        return names
    }
    private static func jarValue(_ jar: [JarCookie], _ name: String) -> String {
        jar.last { $0.name == name }?.value ?? ""
    }
    // 95 版：收发全交系统 HTTPCookieStorage（ephemeral 独立内存罐，
    // 不碰 shared）。手动解析 allHeaderFields 合并的 Set-Cookie 疑把
    // superkey/skey 值截断/串值，jump 回码 5；系统罐按原始多条头收，
    // 重定向每跳也自动收。JarCookie 只做快照导出/诊断，不再发请求。
    private static func jarSnapshot(_ storage: HTTPCookieStorage?)
        -> [JarCookie] {
        (storage?.cookies ?? []).map {
            JarCookie(name: $0.name, value: $0.value,
                      domain: jarNormDomain($0.domain))
        }
    }
    private static func jarSeed(_ storage: HTTPCookieStorage?,
                                _ jar: [JarCookie]) {
        guard let storage else { return }
        for c in jar where !c.value.isEmpty {
            if let cookie = HTTPCookie(properties: [
                .name: c.name, .value: c.value,
                .domain: c.domain, .path: "/",
                .expires: Date(timeIntervalSinceNow: 86400 * 30)
            ]) { storage.setCookie(cookie) }
        }
    }
    // 本步新收/变更的 Cookie 名字@域名（快照 diff，值只比对不外露）；
    // 与响应头名字解析取并集，同值重发也能记到。头解析只取名字，
    // 值绝不进罐（合并头正是怀疑损坏来源）。
    private static func jarStepNames(before: [JarCookie],
                                     after: [JarCookie],
                                     headerNames: [String]) -> [String] {
        var names = headerNames
        for c in after where !before.contains(where: {
            $0.name == c.name && $0.domain == c.domain && $0.value == c.value
        }) {
            let n = (c.name.hasPrefix("ptnick_") ? "ptnick_***" : c.name) + "@" + c.domain
            if !names.contains(n) { names.append(n) }
        }
        return names
    }
    private static func jarHeaderNames(response: URLResponse?,
                                       url: URL) -> [String] {
        var tmp: [JarCookie] = []
        return jarCollect(&tmp, response: response, url: url)
    }
    // 诊断：响应头名清单 + body 前80字（长串打码，check_sig/sig 不外露）
    private static func respDiag(_ response: URLResponse?, _ data: Data) -> String {
        let heads = ((response as? HTTPURLResponse)?.allHeaderFields.keys
            .compactMap { $0 as? String } ?? []).sorted().joined(separator: "|")
        var body = String(decodePtuiData(data).prefix(80))
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        if let re = try? NSRegularExpression(pattern: "[A-Za-z0-9_\\-]{16,}") {
            body = re.stringByReplacingMatches(
                in: body, range: NSRange(body.startIndex..., in: body),
                withTemplate: "***")
        }
        return "头[\(heads)] body:\(body)"
    }
    // 导出给钥匙串的名值表：gamecenter 的 p_skey/pt4_token 存 gc_，
    // 其余同名优先 gamesafe，其次 qq.com 本域，再其他域
    private static func jarExport(_ jar: [JarCookie]) -> [String: String] {
        func score(_ d: String) -> Int {
            // redirect 下发的 p_skey@gamesafe.qq.com 最高优先，
            // 其次 credit.gamesafe，再 qq.com 本域
            if d == "gamesafe.qq.com" { return 4 }
            if d.contains("gamesafe") { return 3 }
            if d == "qq.com" { return 2 }
            return 1
        }
        var out: [String: String] = [:]
        var best: [String: Int] = [:]
        // 99 版真机：游戏扫码 redirect 下发 p_skey/pt4_token@game.qq.com，
        // gamecenter 域没下发。game 那份单独存 gc_ 供同步试（不覆盖
        // gamecenter 真凭证），普通 p_skey 仍按 gamesafe>qq.com 选。
        for c in jar where c.domain.contains("gamecenter")
            && (c.name == "p_skey" || c.name == "pt4_token") {
            out["gc_" + c.name] = c.value
        }
        for c in jar where c.domain == "game.qq.com"
            && (c.name == "p_skey" || c.name == "pt4_token")
            && out["gc_" + c.name] == nil {
            out["gc_" + c.name] = c.value
        }
        for c in jar {
            if c.domain.contains("gamecenter"),
               c.name == "p_skey" || c.name == "pt4_token" {
                continue
            }
            if score(c.domain) >= (best[c.name] ?? 0) {
                best[c.name] = score(c.domain)
                out[c.name] = c.value
            }
        }
        return out
    }

    // 登录成功落到信用分页面时回调全部登录 Cookie（只存本机钥匙串）
    // 第二个参数是 QQ 换游戏中心凭证的诊断（成功/失败哪一步），微信为 nil
    var onLoginSuccess: ((String, String?) -> Void)?
    // 微信扫码试游戏同步回调：拼好票据的接口链接、Cookie、通没通
    var onWeChatGameCK: ((String, String, Bool) -> Void)?
    // 扫码跳转 URL 上抓到的游戏票据参数（uin/key/pass_ticket 等），
    // 116 只拿 Cookie 试同步真机没通，122 起抓票据拼接口再试
    private var wxGameTicket: [String: String] = [:]
    var onClose: (() -> Void)?

    // 单例 processPool：跨多次登录保持 Cookie（Cookie 丢会导致二维码状态失效）
    private static let sharedProcessPool = WKProcessPool()

    // MARK: - Init

    init(platform: Platform, purpose: Purpose = .credit) {
        self.platform = platform
        self.purpose = purpose
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        self.platform = .qq
        self.purpose = .credit
        super.init(coder: coder)
    }

    // MARK: - 严格模拟 JS encodeURIComponent 的百分号编码
    // encodeURIComponent 不编码：A-Z a-z 0-9 - _ . ! ~ * ' ( )
    // 其余字符（含 : / ? & = # + 空格等）全部编码 —— 这正是 URLQueryItem 漏掉的部分
    private static func pctEncode(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-_.!~*'()")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    // MARK: - 构造登录 URL（与视频同款验证版逐字节一致）

    static func loginURL(for platform: Platform) -> URL {
        switch platform {
        case .qq:
            // 照 exe 原样：ptlogin xlogin 二维码页，扫码后 s_url 落
            // credit.gamesafe.qq.com 信用分详情页，Cookie 里带
            // superkey/supertoken，后面当 clientkey 换游戏中心凭证。
            let sURL = "https://credit.gamesafe.qq.com/static/gamecredit_refactor/index.html"
            let urlString = "https://xui.ptlogin2.qq.com/cgi-bin/xlogin"
                + "?appid=536014610&daid=231&style=8&low_login=0&pt_no_auth=1"
                + "&s_url=" + pctEncode(sURL)
            return URL(string: urlString)!
        case .wx:
            let appid = "wxfe1251bd1e58b19e"
            let back = "https://gamecredit.qq.com/static/web/index.html#/creditDetails"
            // middle 回调 URL：backUrl 先编码一次
            let middle = "https://gamecredit.qq.com/login-ui/index.html"
                + "?cPageName=middle"
                + "&type=WX"
                + "&backUrl=" + pctEncode(back)
                + "&appId=" + appid
            // middle 整体再编码一次，作为 redirect_uri（双层编码，与验证版一致）
            let cb = pctEncode(middle)
            let urlString = "https://open.weixin.qq.com/connect/qrconnect"
                + "?appid=" + appid
                + "&scope=snsapi_login"
                + "&redirect_uri=" + cb
                + "&state=x&login_type=jssdk&self_redirect=true&style=white"
            return URL(string: urlString)!
        }
    }

    // 只显示二维码：注入所有 frame，找到二维码图放大居中、白底盖住其余内容；
    // QQ 二维码在 ptlogin iframe 里时，先把 iframe 本身撑满屏。
    static func qrOnlyScript() -> WKUserScript {
        let js = """
        (function(){
          if(window.__qrOnlyTimer) return;
          if(location.hostname.indexOf('gamecredit')>=0) return;
          if(location.hostname==='game.weixin.qq.com') return;
          if(location.hostname.indexOf('gamecenter')>=0) return;
          if(location.hostname.indexOf('gamesafe')>=0) return;
          function findQR(){
            var specific=document.querySelector('.web_qrcode_img_area img,.wrp_code img,.web_qrcode_img_area canvas,.wrp_code canvas');
            if(specific) return specific;
            var els=[].slice.call(document.querySelectorAll('img,canvas'));
            var best=null,bestScore=0;
            els.forEach(function(e){
              var r=e.getBoundingClientRect();
              if(r.width<70||r.height<70) return;
              var ratio=r.width/r.height;
              if(ratio<0.8||ratio>1.25) return;
              var tag=((e.src||'')+' '+(e.id||'')+' '+(e.className||'')+' '+(e.alt||'')).toLowerCase();
              var score=r.width;
              if(tag.indexOf('qr')>=0) score+=10000;
              if(score>bestScore){bestScore=score;best=e;}
            });
            return best;
          }
          function ready(){
            if(window.__kikoReady) return; window.__kikoReady=1;
            try{ window.webkit.messageHandlers.qrReady.postMessage(1); }catch(e){}
          }
          function apply(){
            // 微信：不用白盖（白盖会把码盖没），照参照做法隐藏二维码区域以外的一切
            if(location.hostname.indexOf('weixin')>=0){
              var box=document.querySelector('.web_qrcode_img_area') || document.querySelector('.wrp_code');
              if(!box || box.offsetWidth===0) return;
              var img0=box.querySelector('img');
              if(box.dataset.kikoDone && (!img0 || img0.dataset.kikoDone)){ ready(); return; }
              document.body.style.margin='0'; document.body.style.background='#fff';
              document.documentElement.style.background='#fff';
              var keep=[]; var n=box; while(n && n!==document.body){keep.push(n); n=n.parentElement;}
              Array.prototype.forEach.call(document.body.children,function(c){
                if(keep.indexOf(c)===-1) c.style.display='none';
              });
              keep.forEach(function(e){
                e.style.cssText+=';max-width:none!important;max-height:none!important;margin:0!important;padding:0!important;position:static!important;overflow:visible!important;';
              });
              var img=box.querySelector('img') || box;
              img.style.cssText+=';width:80vw!important;height:80vw!important;max-width:80vw!important;max-height:80vw!important;object-fit:contain!important;display:block!important;';
              box.style.cssText+=';position:fixed!important;top:50%!important;left:50%!important;transform:translate(-50%,-50%)!important;z-index:9999!important;background:#fff!important;';
              if(!document.getElementById('kiko-qr-tip')){
                var tip=document.createElement('div'); tip.id='kiko-qr-tip'; tip.textContent='扫码登录';
                tip.style.cssText='position:fixed;left:0;right:0;top:11%;text-align:center;font-size:26px;font-weight:700;color:#111;z-index:10000;pointer-events:none;';
                document.body.appendChild(tip);
              }
              box.dataset.kikoDone='1'; if(img) img.dataset.kikoDone='1';
              ready();
              return;
            }
            var frames=[].slice.call(document.querySelectorAll('iframe'));
            frames.forEach(function(f){
              var src=(f.src||'').toLowerCase();
              if(f.id==='ptlogin_iframe'||src.indexOf('ptlogin')>=0||src.indexOf('qrconnect')>=0){
                f.style.cssText='position:fixed;inset:0;width:100vw;height:100vh;border:0;z-index:2147483645;background:#fff;';
              }
            });
            // QQ 主页面只撑满 ptlogin iframe，不加白盖（白盖会把 iframe 里的二维码盖住）；
            // 二维码放大由 iframe 内部注入的同一脚本完成
            if(document.getElementById('ptlogin_iframe')) return;
            var qr=findQR(); if(!qr) return;
            // 不提前返回：QQ 页面过几秒会自己改二维码尺寸，每轮都重新钉住
            if(!document.getElementById('__qrOnlyStyle')){
              var st=document.createElement('style'); st.id='__qrOnlyStyle';
              st.textContent='body *{visibility:hidden!important;}#__qrOnlyCover,#__qrOnlyTip{visibility:visible!important;}';
              document.head.appendChild(st);
            }
            if(!document.getElementById('__qrOnlyCover')){
              var cover=document.createElement('div'); cover.id='__qrOnlyCover';
              cover.style.cssText='position:fixed;inset:0;background:#fff;z-index:2147483646;';
              var tip=document.createElement('div'); tip.id='__qrOnlyTip';
              tip.textContent='扫码登录';
              tip.style.cssText='position:fixed;left:0;right:0;top:11%;text-align:center;font-size:22px;font-weight:600;color:#111;z-index:2147483647;font-family:-apple-system;';
              document.body.appendChild(cover); document.body.appendChild(tip);
            }
            var meta=document.querySelector('meta[name=viewport]');
            if(!meta){meta=document.createElement('meta');meta.name='viewport';document.head.appendChild(meta);}
            if(meta.getAttribute('content')!=='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no') meta.setAttribute('content','width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no');
            qr.style.cssText='position:fixed!important;left:50%!important;top:48%!important;transform:translate(-50%,-50%)!important;width:min(78vw,340px)!important;height:min(78vw,340px)!important;max-width:78vw!important;max-height:78vw!important;object-fit:contain!important;z-index:2147483647!important;background:#fff!important;padding:12px!important;box-sizing:border-box!important;visibility:visible!important;transition:none!important;margin:0!important;';
            qr.dataset.kikoDone='1';
            ready();
          }
          var __tries=0;
          window.__qrOnlyTimer=setInterval(function(){ __tries++; apply(); if(__tries>600) clearInterval(window.__qrOnlyTimer); },400); apply();
        })();
        """
        return WKUserScript(source: js, injectionTime: .atDocumentEnd,
                            forMainFrameOnly: false)
    }

    // QQ ptlogin 页：不白盖、不只显示二维码（86 版真机白盖把整页盖住，
    // 只剩关闭按钮）。直接显示完整登录页，只注入 viewport 适配手机宽度，
    // 二维码在原页面里能扫就行。
    static func qqViewportScript() -> WKUserScript {
        let js = """
        (function(){
          if(location.hostname.indexOf('gamesafe')>=0) return;
          function fit(){
            var meta=document.querySelector('meta[name=viewport]');
            if(!meta){meta=document.createElement('meta');meta.name='viewport';document.head.appendChild(meta);}
            meta.setAttribute('content','width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no');
            if(!document.getElementById('__kikoFitStyle')){
              var st=document.createElement('style'); st.id='__kikoFitStyle';
              st.textContent='html,body{max-width:100vw!important;overflow-x:hidden!important;}img,canvas{max-width:100%!important;}';
              document.head.appendChild(st);
            }
          }
          fit();
          setInterval(fit,1000);
        })();
        """
        return WKUserScript(source: js, injectionTime: .atDocumentEnd,
                            forMainFrameOnly: false)
    }

    // MARK: - Lifecycle

    override func loadView() {
        if platform == .qq {
            // QQ 原生二维码页，不建 WebView
            let container = UIView()
            container.backgroundColor = .white
            view = container
            // webView 仍建一个不显示的，微信/收 Cookie 代码路径不空指针
            webView = WKWebView(frame: .zero)
            return
        }
        let config = WKWebViewConfiguration()
        config.processPool = Self.sharedProcessPool
        config.preferences.javaScriptEnabled = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        // QQ 显示完整 ptlogin 页（只适配宽度），微信照旧只显示二维码
        config.userContentController.addUserScript(
            platform == .qq ? Self.qqViewportScript() : Self.qrOnlyScript())
        config.userContentController.add(WeakScriptMessageHandler(self), name: "qrReady")
        config.userContentController.addUserScript(WKUserScript(
            source: "window.WeixinJSBridge=window.WeixinJSBridge||{invoke:function(n,p,cb){if(cb)cb({err_msg:n+':ok'})},on:function(){},call:function(){}};document.addEventListener('DOMContentLoaded',function(){var e=document.createEvent('Event');e.initEvent('WeixinJSBridgeReady',true,true);document.dispatchEvent(e)});",
            injectionTime: .atDocumentStart, forMainFrameOnly: false))

        webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        // QQ 完整登录页允许上下滑看全，微信二维码页锁滚动
        webView.scrollView.isScrollEnabled = platform == .qq
        webView.scrollView.bounces = false
        webView.backgroundColor = .white
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = purpose == .gameCenter ? "游戏扫码登录"
            : platform == .qq ? "QQ扫码登录" : "微信扫码登录"

        let closeButton = UIButton(type: .system)
        closeButton.setTitle("关闭", for: .normal)
        closeButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        closeButton.backgroundColor = UIColor.white.withAlphaComponent(0.92)
        closeButton.layer.cornerRadius = 18
        closeButton.layer.borderWidth = 0.5
        closeButton.layer.borderColor = UIColor.systemGray4.cgColor
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(close), for: .touchUpInside)
        view.addSubview(closeButton)
        self.closeButton = closeButton
        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            closeButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            closeButton.widthAnchor.constraint(equalToConstant: 72),
            closeButton.heightAnchor.constraint(equalToConstant: 36)
        ])

        let cover = UIView()
        cover.backgroundColor = .white
        cover.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cover)
        view.bringSubviewToFront(closeButton)
        self.coverView = cover
        NSLayoutConstraint.activate([
            cover.topAnchor.constraint(equalTo: view.topAnchor),
            cover.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            cover.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.hideCover()
        }

        if platform == .qq {
            setupNativeQR()
            qrTask = Task { [weak self] in await self?.runNativeQRLogin() }
            return
        }
        // 微信先游戏中心抓 ck，再信用分（参照 CK.swift 顺序）
        wxGameFirst = true
        webView.load(URLRequest(url: URL(string:
            "https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html")!))
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        hideCover()
    }

    private func hideCover() {
        guard let cover = coverView else { return }
        coverView = nil
        UIView.animate(withDuration: 0.25, animations: { cover.alpha = 0 }) { _ in
            cover.removeFromSuperview()
        }
    }

    @objc private func close() {
        qrTask?.cancel()
        gameCenterTimeout?.cancel()
        if !reportedLogin, !creditCookies.isEmpty {
            reportedLogin = true
            onLoginSuccess?(Self.cookieString(creditCookies), exchangeDiagnostic)
        }
        dismiss(animated: true) { [weak self] in self?.onClose?() }
    }

    private static func cookieString(_ byName: [String: String]) -> String {
        byName.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: "; ")
    }

    // 收全部 qq.com Cookie。gamecenter 域的 p_skey/pt4_token 单独存成
    // gc_p_skey/gc_pt4_token，不和信用分/graph 域的同名 p_skey 互相覆盖，
    // 同步游戏时间时优先用 gc_ 那份。
    private func collectCookies(_ done: @escaping ([String: String]) -> Void) {
        webView.configuration.websiteDataStore.httpCookieStore
            .getAllCookies { cookies in
                var byName: [String: String] = [:]
                let sorted = cookies.sorted {
                    ($0.domain.contains("gamecredit") ? 1 : 0)
                        < ($1.domain.contains("gamecredit") ? 1 : 0)
                }
                for cookie in sorted
                where cookie.domain.hasSuffix("qq.com")
                    || cookie.domain.contains("weixin") {
                    if cookie.domain.contains("gamecenter") {
                        if cookie.name == "p_skey" {
                            byName["gc_p_skey"] = cookie.value
                        } else if cookie.name == "pt4_token" {
                            byName["gc_pt4_token"] = cookie.value
                        } else if byName[cookie.name] == nil {
                            byName[cookie.name] = cookie.value
                        }
                    } else {
                        byName[cookie.name] = cookie.value
                    }
                }
                DispatchQueue.main.async { done(byName) }
            }
    }

    // 第二段：照 Q币信用分查询.exe 原理（静态分析，未运行）换游戏中心凭证。
    // exe 扫码 appid 536014610/daid 231，扫码后 login_key 取
    // superkey>supertoken>clientkey>skey 当 clientkey：
    // 1) pt_get_pskey?clientuin&clientkey&domain=gamecenter/youxi
    //    &appid=549000912&daid=5&pt_aid=549000912&pt_3rd_aid=0&pt_local_tk
    // 2) jump?clientuin&clientkey&u1=youxi/w.gamecenter
    //    &pt_3rd_aid=0&ptopt=1&style=40&has_onekey=1（不跟重定向，
    //    Cookie 只带 clientuin/clientkey，移动 UA，Referer 为 549 xlogin）
    //    响应 ptuiCB 里的 check_sig 地址再请求一次，最后打开目标页。
    // 81 版 jump 参数带 keyindex/pt_aid 等且没走 pt_get_pskey，真机 403；
    // 这次按 exe 原参数走。收 gamecenter 域 p_skey/pt4_token 存 gc_。
    private func startGameCenterLogin() {
        inGameCenterPhase = true
        showCover(text: "正在同步…")
        let timeout = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.exchangeDiagnostic == nil {
                self.exchangeDiagnostic = "换游戏中心凭证超时（20秒没换完）"
            }
            self.finishLogin()
        }
        gameCenterTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: timeout)
        Task { [weak self] in
            guard let self else { return }
            let (gc, diagnostic) = await Self.exchangeGameCenterCookies(
                from: self.creditCookies, jar: self.nativeJar,
                reuseSession: self.nativeSession,
                reuseStorage: self.nativeStorage,
                reuseDelegate: self.nativeNoRedirect)
            let fullDiagnostic = (self.nativeSteps.isEmpty ? ""
                : "扫码段：" + self.nativeSteps.joined(separator: "，") + "。")
                + diagnostic
            await MainActor.run {
                for (k, v) in gc { self.creditCookies[k] = v }
                if self.exchangeDiagnostic == nil {
                    self.exchangeDiagnostic = fullDiagnostic
                }
                self.finishLogin()
            }
        }
    }

    // 返回换到的 gc_ 凭证和一步步诊断（不含任何 Cookie 值），
    // 诊断显示在扫码完成提示里，真机失败能看出卡在哪一步。
    private static func exchangeGameCenterCookies(
        from cookies: [String: String], jar seedJar: [JarCookie],
        reuseSession: URLSession? = nil,
        reuseStorage: HTTPCookieStorage? = nil,
        reuseDelegate: NoRedirectDelegate? = nil
    ) async -> ([String: String], String) {
        func digits(_ v: String?) -> String {
            (v ?? "").filter { $0.isNumber }
        }
        let uin = ["superuin", "pt2gguin", "uin", "p_uin"]
            .map { digits(cookies[$0]) }.first { !$0.isEmpty } ?? ""
        // 96 版 gc 罐 22 个 Cookie 齐仍 jump 码 5，当时 loginKey 用
        // skey（长 10）；exe gc 段顺序 superkey>supertoken>clientkey>skey。
        // 97 版候选逐个试（同值跳过），任一 jump 码 0 或拿到
        // gc_p_skey 为准，不再只押第一个。
        var seenKeys = Set<String>()
        let candidates: [(name: String, value: String)] =
            ["superkey", "supertoken", "clientkey", "skey"].compactMap { name in
                let v = cookies[name] ?? ""
                guard !v.isEmpty, seenKeys.insert(v).inserted else { return nil }
                return (name, v)
            }
        let loginKey = candidates.first?.value ?? ""
        guard !uin.isEmpty else {
            return ([:], "换游戏中心凭证失败：扫码 Cookie 里没 QQ 号")
        }
        guard !loginKey.isEmpty else {
            return ([:], "换游戏中心凭证失败：扫码 Cookie 里没 superkey/supertoken")
        }
        var steps: [String] = ["loginKey候选="
            + candidates.map { "\($0.name)长\($0.value.count)" }
                .joined(separator: "/")
            + " superkey长\((cookies["superkey"] ?? "").count)"
            + " skey长\((cookies["skey"] ?? "").count)"
            + " clientuin格式="
            + (uin.allSatisfy { $0.isNumber } ? "纯数字\(uin.count)位"
               : "非纯数字\(uin.count)位")]
        let ptLocalTk = cookies["pt_local_token"] ?? ""
        let mobileUA = "Mozilla/5.0 (Linux; Android 13; SM-G991B) "
            + "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 "
            + "Mobile Safari/537.36 QQ/9.0.95"
        let jumpReferer = "https://xui.ptlogin2.qq.com/cgi-bin/xlogin"
            + "?appid=549000912&daid=5&style=25"
            + "&s_url=https%3A%2F%2Fgame.qq.com%2F"
        // 域名分罐续用扫码段的罐（exe 同一 session 走到底）；
        // 网页扫码进来没罐时按 .qq.com 播种
        var jar = seedJar
        if jar.isEmpty {
            jar = cookies.filter { !$0.value.isEmpty }.map {
                JarCookie(name: $0.key, value: $0.value, domain: "qq.com")
            }
        }
        // 原生扫码进来：复用扫码段同一 ephemeral session/storage，
        // 罐里已有全部扫码 Cookie，不播种（95 版播种真机读不到）。
        // 网页扫码进来没 session 时才新开罐播种。
        let storage: HTTPCookieStorage?
        let noRedirect: NoRedirectDelegate
        let session: URLSession
        if let reuseSession, let reuseStorage, let reuseDelegate {
            storage = reuseStorage
            noRedirect = reuseDelegate
            session = reuseSession
            jar = jarSnapshot(storage)
            steps.append("gc复用扫码session罐Cookie数=\(jar.count)")
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 8
            config.timeoutIntervalForResource = 12
            config.httpCookieAcceptPolicy = .always
            config.httpShouldSetCookies = true
            storage = config.httpCookieStorage
            jarSeed(storage, jar)
            jar = jarSnapshot(storage)
            noRedirect = NoRedirectDelegate()
            session = URLSession(configuration: config, delegate: noRedirect,
                                 delegateQueue: nil)
            steps.append("gc新开罐播种Cookie数=\(jar.count)")
        }
        noRedirect.onRedirect = { resp, url in
            jarHeaderNames(response: resp, url: url)
        }
        func request(_ urlString: String, follow: Bool,
                     extraCookies: [String: String] = [:])
            async -> (status: Int, text: String, setNames: [String], diag: String) {
            guard let url = URL(string: urlString) else { return (0, "", [], "") }
            // extraCookies（jump 的 clientuin/clientkey）种进系统罐
            // 限定 ptlogin2 域，不手写 Cookie 头（会与系统头打架）
            if !extraCookies.isEmpty {
                jarSeed(storage, extraCookies.map {
                    JarCookie(name: $0.key, value: $0.value,
                              domain: "ssl.ptlogin2.qq.com")
                })
            }
            var req = URLRequest(url: url)
            req.timeoutInterval = 8
            req.httpShouldHandleCookies = true
            req.setValue(mobileUA, forHTTPHeaderField: "User-Agent")
            req.setValue(jumpReferer, forHTTPHeaderField: "Referer")
            req.setValue("*/*", forHTTPHeaderField: "Accept")
            req.setValue("zh-CN,zh;q=0.9", forHTTPHeaderField: "Accept-Language")
            if !steps.contains(where: { $0.hasPrefix("pskey/jump请求Cookie名") }),
               urlString.contains("pt_get_pskey") {
                let names = (storage?.cookies(for: url) ?? [])
                    .map { $0.name }.sorted()
                steps.append("pskey/jump请求Cookie名=["
                    + names.joined(separator: ",") + "]")
            }
            let before = jar
            noRedirect.follow = follow
            noRedirect.hopNames = []
            guard let (data, response) = try? await session.data(for: req)
            else { return (0, "", [], "网络失败") }
            jar = jarSnapshot(storage)
            let setNames = jarStepNames(
                before: before, after: jar,
                headerNames: noRedirect.hopNames
                    + jarHeaderNames(response: response, url: url))
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return (status, decodePtuiData(data), setNames,
                    respDiag(response, data))
        }
        func ptuiCode(_ text: String) -> String {
            for pattern in ["ptui_qlogin_CB\\s*\\(\\s*'([^']*)'",
                            "ptuiCB\\s*\\(\\s*'([^']*)'"] {
                if let re = try? NSRegularExpression(pattern: pattern),
                   let m = re.firstMatch(
                       in: text, range: NSRange(text.startIndex..., in: text)),
                   let r = Range(m.range(at: 1), in: text) {
                    return String(text[r])
                }
            }
            return "无回调"
        }
        func diag(_ label: String,
                  _ r: (status: Int, text: String, setNames: [String], diag: String),
                  code: Bool = false) {
            let names = r.setNames.isEmpty ? "无"
                : r.setNames.joined(separator: ",")
            steps.append("\(label)=\(r.status == 0 ? "网络失败" : String(r.status))"
                + (code ? "/\(ptuiCode(r.text))" : "") + "[\(names)]")
        }
        // enrich 顺序照 exe：pt_get_pskey 游戏中心两域
        // → pt_get_ams_skey（gameact/ams，appid 101478665/daid 383）
        // → jump 三目标（youxi/w/gameact）跟 check_sig 再打开目标页。
        // 每候选先探 pskey gamecenter + jump youxi，码 0 或拿到
        // gc_p_skey 才补齐其余步；不行换下一候选，避免四候选全跑超时。
        func ptGetPskey(_ cand: (name: String, value: String),
                        domains: [String], appid: String, daid: String) async {
            for domain in domains {
                var u = "https://ssl.ptlogin2.qq.com/pt_get_pskey?clientuin=" + uin
                    + "&clientkey=" + pctEncode(cand.value) + "&domain=" + domain
                    + "&appid=" + appid + "&daid=" + daid
                    + "&pt_aid=" + appid + "&pt_3rd_aid=0"
                if !ptLocalTk.isEmpty { u += "&pt_local_tk=" + ptLocalTk }
                diag("[\(cand.name)] pt_get_pskey \(domain)",
                     await request(u, follow: true))
            }
        }
        func jumpTarget(_ cand: (name: String, value: String),
                        _ target: String) async -> String {
            let name = target.contains("youxi") ? "youxi"
                : target.contains("gameact") ? "gameact" : "w"
            let u = "https://ssl.ptlogin2.qq.com/jump?clientuin=" + uin
                + "&clientkey=" + pctEncode(cand.value)
                + "&u1=" + pctEncode(target)
                + "&pt_3rd_aid=0&ptopt=1&style=40&has_onekey=1"
            let r = await request(
                u, follow: false,
                extraCookies: ["clientuin": uin, "clientkey": cand.value])
            diag("[\(cand.name)] jump \(name)", r, code: true)
            if let checkSig = extractJumpURL(r.text) {
                diag("[\(cand.name)] check_sig \(name)",
                     await request(checkSig, follow: true))
            }
            diag("[\(cand.name)] 打开 \(name)",
                 await request(target, follow: true))
            return ptuiCode(r.text)
        }
        var winner: String? = nil
        for cand in candidates {
            await ptGetPskey(cand, domains: ["gamecenter.qq.com"],
                             appid: "549000912", daid: "5")
            let code = await jumpTarget(
                cand, "https://youxi.gamecenter.qq.com/")
            if code == "0" || jarExport(jar)["gc_p_skey"] != nil {
                winner = cand.name
                steps.append("胜出key=\(cand.name)")
                await ptGetPskey(cand, domains: ["youxi.gamecenter.qq.com"],
                                 appid: "549000912", daid: "5")
                await ptGetPskey(cand, domains: ["gameact.qq.com",
                                                 "ams.game.qq.com"],
                                 appid: "101478665", daid: "383")
                _ = await jumpTarget(cand, "https://w.gamecenter.qq.com/")
                _ = await jumpTarget(cand, "https://gameact.qq.com/")
                break
            }
            steps.append("[\(cand.name)] 未通换下一候选")
        }
        if winner == nil { steps.append("四候选全未通") }
        // _pick_pskey：优先 gamecenter 域的 p_skey，没有才退任意 p_skey
        var out: [String: String] = [:]
        let exported = jarExport(jar)
        if let v = exported["gc_p_skey"] { out["gc_p_skey"] = v }
        if let v = exported["gc_pt4_token"] { out["gc_pt4_token"] = v }
        // 换到的新 skey/p_skey（gamesafe/qq.com）一并回写，
        // 查分过期可能就是旧值没刷新
        for name in ["skey", "p_skey", "pt4_token", "superkey", "supertoken"] {
            if let v = exported[name] { out[name] = v }
        }
        session.invalidateAndCancel()
        let head = out["gc_p_skey"] != nil
            ? "游戏中心凭证换好了（gc_p_skey 已拿到）"
            : "换游戏中心凭证失败：没拿到 gc_p_skey"
        return (out, head + "。诊断：" + steps.joined(separator: "，"))
    }

    private static func extractJumpURL(_ text: String) -> String? {
        let patterns = [
            "ptui_qlogin_CB\\s*\\(\\s*'0'\\s*,\\s*'([^']+)'",
            "ptuiCB\\s*\\(\\s*'0'\\s*,\\s*'[^']*'\\s*,\\s*'([^']+)'"
        ]
        for pattern in patterns {
            if let re = try? NSRegularExpression(pattern: pattern),
               let m = re.firstMatch(
                   in: text, range: NSRange(text.startIndex..., in: text)),
               let r = Range(m.range(at: 1), in: text) {
                return String(text[r]).replacingOccurrences(of: "\\", with: "")
            }
        }
        return nil
    }

    private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
        var follow = true
        // 91 版主因：follow 时 URLSession 只交回最终响应，中间跳
        // （pt_get_pskey/check_sig 的 302）Set-Cookie 全丢；
        // exe requests 每跳都进罐。这里每跳先收进罐再放行，
        // 并把该跳 Set-Cookie 名字记进 hopNames 供诊断。
        var onRedirect: ((HTTPURLResponse, URL) -> [String])?
        var hopNames: [String] = []
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            if let url = response.url {
                hopNames += onRedirect?(response, url) ?? []
            }
            completionHandler(follow ? request : nil)
        }
    }

    private func finishLogin() {
        guard !reportedLogin else { return }
        reportedLogin = true
        gameCenterTimeout?.cancel()
        // 等会话 Cookie 落稳再收
        if platform == .qq {
            let cookieString = Self.cookieString(creditCookies)
            if !cookieString.isEmpty {
                closeButton?.setTitle("完成", for: .normal)
                onLoginSuccess?(cookieString, exchangeDiagnostic)
            }
            hideCover()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self else { return }
            self.collectCookies { final in
                var merged = self.creditCookies
                for (name, value) in final { merged[name] = value }
                // gs_code/gs_id 以信用分那份为准，游戏中心阶段不该动它
                for name in ["gs_code", "gs_id"] {
                    if let v = self.creditCookies[name] { merged[name] = v }
                }
                let cookieString = Self.cookieString(merged)
                if !cookieString.isEmpty {
                    self.closeButton?.setTitle("完成", for: .normal)
                    self.onLoginSuccess?(cookieString, self.exchangeDiagnostic)
                }
                self.tryWeChatGameSync()
            }
        }
    }


    private func tryWeChatGameSync() {
        hideCover()
        if !wxGameCK.isEmpty {
            let cookie = wxGameCK.map { "\($0.key)=\($0.value)" }
                .joined(separator: "; ")
            onWeChatGameCK?(
                "https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist",
                cookie, true)
            dismiss(animated: true)
            return
        }
        if let url = URL(string: "https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html") {
            webView.load(URLRequest(url: url))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 25.0) { [weak self] in
            guard let self else { return }
            // profile 页跳转后地址上也可能带票据，一起抓
            if let url = self.webView.url,
               let comp = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                for item in comp.queryItems ?? []
                where ["uin", "key", "pass_ticket", "exportkey",
                       "auth_session_id", "openid", "build_version"].contains(item.name) {
                    if let v = item.value, !v.isEmpty { self.wxGameTicket[item.name] = v }
                }
            }
            // 在游戏页里面直接请求，让页面自己的登录态带过去
            let js = """
            fetch('https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist', {credentials:'include'})
              .then(r => r.text()).then(t => t).catch(e => '')
            """
            self.webView.evaluateJavaScript(js) { [weak self] result, _ in
                guard let self else { return }
                if let text = result as? String,
                   let data = text.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   json["my_game_list"] != nil {
                    self.collectCookies { cookies in
                        var comps = URLComponents(string: "https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist")!
                        if !self.wxGameTicket.isEmpty {
                            comps.queryItems = self.wxGameTicket
                                .sorted { $0.key < $1.key }
                                .map { URLQueryItem(name: $0.key, value: $0.value) }
                        }
                        self.onWeChatGameCK?(comps.url?.absoluteString ?? "", Self.cookieString(cookies), true)
                        self.hideCover()
                    }
                    return
                }
                self.collectCookies { cookies in
                let cookieString = Self.cookieString(cookies)
                var comps = URLComponents(string: "https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist")!
                if !self.wxGameTicket.isEmpty {
                    comps.queryItems = self.wxGameTicket
                        .sorted { $0.key < $1.key }
                        .map { URLQueryItem(name: $0.key, value: $0.value) }
                }
                guard let api = comps.url else {
                    self.onWeChatGameCK?("", cookieString, false); self.hideCover(); return
                }
                var req = URLRequest(url: api)
                req.setValue(cookieString, forHTTPHeaderField: "Cookie")
                req.setValue("https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html", forHTTPHeaderField: "Referer")
                URLSession.shared.dataTask(with: req) { data, _, _ in
                    let ok = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }?["my_game_list"] != nil
                    DispatchQueue.main.async {
                        self.onWeChatGameCK?(api.absoluteString, cookieString, ok)
                        self.hideCover()
                    }
                }.resume()
                }
            }
        }
    }

    private func showCover(text: String) {
        hideCover()
        let cover = UIView()
        cover.backgroundColor = .white
        cover.translatesAutoresizingMaskIntoConstraints = false
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        cover.addSubview(label)
        view.addSubview(cover)
        if let closeButton { view.bringSubviewToFront(closeButton) }
        coverView = cover
        NSLayoutConstraint.activate([
            cover.topAnchor.constraint(equalTo: view.topAnchor),
            cover.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            cover.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            label.centerXAnchor.constraint(equalTo: cover.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: cover.centerYAnchor)
        ])
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        hideCover()
        guard let url = webView.url, let host = url.host else { return }
        if wxGameFirst {
            webView.configuration.websiteDataStore.httpCookieStore
                .getAllCookies { [weak self] cookies in
                    guard let self, self.wxGameFirst else { return }
                    let wx = cookies.filter { $0.domain.contains("weixin.qq.com") }
                    guard wx.contains(where: { $0.name == "ck" && !$0.value.isEmpty })
                    else { return }
                    for c in wx { self.wxGameCK[c.name] = c.value }
                    self.wxGameFirst = false
                    DispatchQueue.main.async {
                        self.webView.load(URLRequest(
                            url: Self.loginURL(for: .wx)))
                    }
                }
            return
        }
        if inGameCenterPhase { return }
        // QQ ptlogin 落 credit.gamesafe.qq.com 信用分详情页，
        // 微信落 gamecredit.qq.com#/creditDetails；两者都算扫码成功
        let landedCredit = host.hasSuffix("gamesafe.qq.com")
            || (host == "gamecredit.qq.com"
                && url.absoluteString.contains("creditDetails"))
        guard !reportedLogin, landedCredit else { return }
        if platform == .wx {
            finishLogin()
            return
        }
        finishLogin()
    }


    // MARK: - QQ 原生二维码（照 exe api.py 参数原样，静态反汇编核对）
    // 常量：QR_APPID=536014610 QR_DAID=231 QR_STYLE=8 QR_JS_VER=24090913
    // QR_PT_3RD_AID=0 QR_U1=credit.gamesafe.../gamecredit_refactor/index.html
    // QR_REFERER=https://credit.gamesafe.qq.com/ UA=Windows Chrome 131
    private static let qrUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        + "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    private static let qrU1 =
        "https://credit.gamesafe.qq.com/static/gamecredit_refactor/index.html"
    // 游戏中心单独扫码：98 版用 549000912/daid5 落 youxi 真机轮询
    // 403（2026-12-23 上海机实测同参数 poll 403；549 是 QQ 空间
    // appid，u1 必须配 qzone 才不 403）。99 版改游戏 appid
    // 21000501/daid 8 落 game.qq.com，上海机实测 poll 200 状态66。
    private var qrAppID: String { purpose == .gameCenter ? "21000501" : "536014610" }
    private var qrDaid: String { purpose == .gameCenter ? "8" : "231" }
    private var qrStyle: String { purpose == .gameCenter ? "25" : "8" }
    private var qrTarget: String {
        purpose == .gameCenter ? "https://game.qq.com/" : Self.qrU1
    }
    private var qrXloginURL: String {
        "https://xui.ptlogin2.qq.com/cgi-bin/xlogin?appid=" + qrAppID
            + "&daid=" + qrDaid + "&style=" + qrStyle
            + "&low_login=0&pt_no_auth=1&s_url=" + Self.pctEncode(qrTarget)
    }

    private func setupNativeQR() {
        let title = UILabel()
        title.text = purpose == .gameCenter ? "游戏扫码" : "扫码登录"
        title.font = .systemFont(ofSize: 26, weight: .bold)
        title.textAlignment = .center
        let image = UIImageView()
        image.contentMode = .scaleAspectFit
        image.backgroundColor = .white
        let status = UILabel()
        status.text = "正在获取二维码…"
        status.font = .systemFont(ofSize: 16)
        status.textColor = .secondaryLabel
        status.textAlignment = .center
        status.numberOfLines = 0
        let diag = UILabel()
        diag.font = .systemFont(ofSize: 12)
        diag.textColor = .tertiaryLabel
        diag.textAlignment = .center
        diag.numberOfLines = 0
        for v in [title, image, status, diag] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }
        qrImageView = image
        qrStatusLabel = status
        qrDiagLabel = diag
        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 70),
            title.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            title.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            image.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            image.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -30),
            image.widthAnchor.constraint(equalToConstant: 280),
            image.heightAnchor.constraint(equalToConstant: 280),
            status.topAnchor.constraint(equalTo: image.bottomAnchor, constant: 24),
            status.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            status.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            diag.topAnchor.constraint(equalTo: status.bottomAnchor, constant: 8),
            diag.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            diag.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
        hideCover()
    }

    private func setQRDiag(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.qrDiagLabel?.text = nil
        }
    }

    private func setQRStatus(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.qrStatusLabel?.text = text
        }
    }

    // ptqrtoken：h=0; for ch in qrsig: h=(h+(h<<5)+ord(ch)) & 0x7fffffff
    private static func ptqrtoken(_ qrsig: String) -> Int {
        var h = 0
        for scalar in qrsig.unicodeScalars {
            h = (h + (h << 5) + Int(scalar.value)) & 2147483647
        }
        return h
    }

    private func runNativeQRLogin() async {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieAcceptPolicy = .always
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 12
        config.httpShouldSetCookies = true
        let storage = config.httpCookieStorage
        let noRedirect = NoRedirectDelegate()
        let session = URLSession(configuration: config, delegate: noRedirect,
                                 delegateQueue: nil)
        nativeSession = session
        nativeStorage = storage
        nativeNoRedirect = noRedirect
        // 系统罐收发（ephemeral 独立内存 storage，不碰 shared）；
        // jar 只是每步后从 storage 拍的快照，供读 qrsig/pt_login_sig、
        // 导出和诊断。88 版读不到是 httpShouldSetCookies=false 关了收。
        var jar: [JarCookie] = []
        noRedirect.onRedirect = { resp, url in
            Self.jarHeaderNames(response: resp, url: url)
        }
        func cookie(_ name: String) -> String { Self.jarValue(jar, name) }
        func get(_ urlString: String, headers: [String: String],
                 follow: Bool = true) async -> (Int, Data, [String], String) {
            guard let url = URL(string: urlString) else { return (0, Data(), [], "") }
            var req = URLRequest(url: url)
            req.timeoutInterval = 8
            req.httpShouldHandleCookies = true
            for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
            let before = jar
            noRedirect.follow = follow
            noRedirect.hopNames = []
            guard let (data, response) = try? await session.data(for: req)
            else { return (0, Data(), [], "网络失败") }
            // 中间跳 Set-Cookie 系统罐每跳自动收，快照 diff 记名字
            jar = Self.jarSnapshot(storage)
            let setNames = Self.jarStepNames(
                before: before, after: jar,
                headerNames: noRedirect.hopNames
                    + Self.jarHeaderNames(response: response, url: url))
            return ((response as? HTTPURLResponse)?.statusCode ?? 0, data,
                    setNames, Self.respDiag(response, data))
        }
        let baseHeaders = ["User-Agent": Self.qrUA,
                           "Referer": purpose == .gameCenter
                               ? "https://game.qq.com/"
                               : "https://credit.gamesafe.qq.com/",
                           "Accept": "*/*"]
        // fetch_qr_image：xlogin 拿 pt_login_sig，ptqrshow 拿图+qrsig
        func fetchQR() async -> (loginSig: String, qrsig: String)? {
            let (status, _, _, _) = await get(qrXloginURL, headers: baseHeaders)
            guard status < 400, status != 0 else { return nil }
            let loginSig = cookie("pt_login_sig")
            var headers = baseHeaders
            headers["Referer"] = qrXloginURL
            let showURL = "https://ssl.ptlogin2.qq.com/ptqrshow?appid=" + qrAppID
                + "&e=2&l=M&s=3&d=120&v=4&t=\(Double.random(in: 0..<1))"
                + "&daid=" + qrDaid + "&pt_3rd_aid=0"
            let (showStatus, data, _, _) = await get(showURL, headers: headers)
            guard showStatus < 400, data.count >= 100,
                  let image = UIImage(data: data) else { return nil }
            await MainActor.run { [weak self] in
                self?.qrImageView?.image = image
            }
            return (loginSig, cookie("qrsig"))
        }
        guard var qr = await fetchQR() else {
            setQRStatus("二维码获取失败，关掉重试")
            return
        }
        setQRStatus("用手机 QQ 扫码")
        let pollHeaders = ["User-Agent": Self.qrUA, "Referer": qrXloginURL,
                           "Accept": "*/*", "Accept-Language": "zh-CN,zh;q=0.9",
                           "Connection": "keep-alive", "Cache-Control": "no-cache",
                           "Pragma": "no-cache", "Sec-Fetch-Dest": "script",
                           "Sec-Fetch-Mode": "no-cors", "Sec-Fetch-Site": "same-site"]
        // qr_login_loop 默认 max_rounds=180 interval=1.0 refresh_every=55
        for round in 0..<180 {
            if Task.isCancelled { return }
            if round > 0, round % 55 == 0, let fresh = await fetchQR() {
                qr = fresh
                setQRStatus("二维码已刷新，请重新扫码")
            }
            // refresh_qr_cookies：轮询时以 Cookie 里的新值为准
            let loginSig = cookie("pt_login_sig").isEmpty
                ? qr.loginSig : cookie("pt_login_sig")
            let qrsig = cookie("qrsig").isEmpty ? qr.qrsig : cookie("qrsig")
            var params: [(String, String)] = [
                ("u1", qrTarget), ("ptqrtoken", String(Self.ptqrtoken(qrsig))),
                ("ptredirect", "0"), ("h", "1"), ("t", "1"), ("g", "1"),
                ("from_ui", "1"), ("ptlang", "2052"),
                ("action", "0-0-\(Int(Date().timeIntervalSince1970 * 1000))"),
                ("js_ver", "24090913"), ("js_type", "1"),
                ("login_sig", loginSig), ("pt_uistyle", qrStyle),
                ("aid", qrAppID), ("daid", qrDaid), ("pt_3rd_aid", "0")
            ]
            if !cookie("pt_local_token").isEmpty {
                params.append(("pt_local_token", cookie("pt_local_token")))
            }
            if !cookie("uikey").isEmpty {
                params.append(("uikey", cookie("uikey")))
            }
            let query = params.map { $0.0 + "=" + Self.pctEncode($0.1) }
                .joined(separator: "&")
            let (status, data, _, _) = await get(
                "https://ssl.ptlogin2.qq.com/ptqrlogin?" + query,
                headers: pollHeaders)
            let text = Self.decodePtuiData(data)
            let (code, redirect, msg) = Self.parsePtui(text)
            // 诊断带响应前30字看格式（ptuiCB 状态段无敏感值；去掉换行）
            let snippet = String(text.prefix(30))
                .replacingOccurrences(of: "\n", with: " ")
                .replacingOccurrences(of: "\r", with: " ")
            setQRDiag("轮询 HTTP\(status) 状态码\(code.isEmpty ? "无" : code)"
                + " qrsig\(qrsig.count)字 login_sig\(loginSig.count)字"
                + " 响应:\(snippet)")
            if status == 403 {
                setQRStatus("403 被拦截，关掉代理/VPN 后重试")
                return
            }
            switch code {
            case "0":
                setQRStatus("登录成功，正在同步…")
                await finalizeNativeLogin(session: session, jarProvider: { jar },
                                          redirect: redirect,
                                          get: { u, h, f in await get(u, headers: h, follow: f) })
                return
            case "65":
                setQRStatus("二维码失效，正在刷新…")
                if let fresh = await fetchQR() { qr = fresh }
                setQRStatus("用手机 QQ 扫码")
            case "67", "68":
                setQRStatus("已扫描，请在手机 QQ 点确认")
            case "66":
                setQRStatus("等待扫码")
            case "23013":
                setQRStatus("登录接口版本过低")
                return
            default:
                if msg.contains("已扫描") || msg.contains("认证中") {
                    setQRStatus("已扫描，请在手机 QQ 点确认")
                } else if msg.contains("失效") {
                    if let fresh = await fetchQR() { qr = fresh }
                    setQRStatus("用手机 QQ 扫码")
                }
            }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }
        setQRStatus("扫码超时，关掉重试")
    }

    // ptqrlogin 响应可能是 GBK 编码（89 版真机 HTTP200 状态码无）：
    // UTF-8 严格解，失败试 GB18030，再退 Latin1 保住 ASCII 段
    private static func decodePtuiData(_ data: Data) -> String {
        if let s = String(data: data, encoding: .utf8) { return s }
        let gb = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        if let s = String(data: data, encoding: gb) { return s }
        return String(data: data, encoding: .isoLatin1) ?? ""
    }

    // parse_ptui_response：ptuiCB('code','sub','url','flag','msg')
    // exe 正则同款但大小写不敏感；89 版真机解析不到，放宽：单双引号、
    // sub/flag 可空可非数字、msg 可缺；仍不中就只抓第一个状态码；
    // 再不中照 exe 返回响应前120字当 msg 供文字判断
    private static func parsePtui(_ text: String) -> (String, String, String) {
        let q = "['\"]"
        let pattern = "ptuiCB\\s*\\(\\s*\(q)(\\d+)\(q)\\s*,\\s*\(q)[^'\"]*\(q)\\s*,"
            + "\\s*\(q)([^'\"]*)\(q)(?:\\s*,\\s*\(q)[^'\"]*\(q))?"
            + "(?:\\s*,\\s*\(q)([^'\"]*)\(q))?"
        if let re = try? NSRegularExpression(pattern: pattern,
                                             options: [.caseInsensitive]),
           let m = re.firstMatch(
               in: text, range: NSRange(text.startIndex..., in: text)) {
            func group(_ i: Int) -> String {
                guard i < m.numberOfRanges,
                      m.range(at: i).location != NSNotFound,
                      let r = Range(m.range(at: i), in: text) else { return "" }
                return String(text[r])
            }
            return (group(1), group(2), group(3))
        }
        if let re = try? NSRegularExpression(
            pattern: "ptuiCB\\s*\\(\\s*['\"](\\d+)['\"]",
            options: [.caseInsensitive]),
           let m = re.firstMatch(
               in: text, range: NSRange(text.startIndex..., in: text)),
           let r = Range(m.range(at: 1), in: text) {
            return (String(text[r]), "", String(text.prefix(120)))
        }
        if text.contains("登录成功") { return ("0", "", "登录成功") }
        return ("", "", String(text.prefix(120)))
    }

    // complete_qr_login 全流程照 exe 顺序：
    // finalize_gamesafe_session（pt_get_pskey 三域→redirect→jump
    // 不跟→信用分两页）→ finalize_pay_session（redirect→信用分两页
    // →my.pay→pay）→ enrich 游戏中心（startGameCenterLogin）。
    // 90 版少 pay 段、罐不分域名。每步诊断记 Set-Cookie 名字@域名。
    private func finalizeNativeLogin(
        session: URLSession, jarProvider: () -> [JarCookie],
        redirect: String,
        get: (String, [String: String], Bool) async -> (Int, Data, [String], String)
    ) async {
        if purpose == .gameCenter {
            await finalizeGameCenterNativeLogin(
                session: session, jarProvider: jarProvider,
                redirect: redirect, get: get)
            return
        }
        func cookie(_ name: String) -> String {
            Self.jarValue(jarProvider(), name)
        }
        func step(_ label: String, _ r: (Int, Data, [String], String)) {
            let names = r.2.isEmpty ? "无" : r.2.joined(separator: ",")
            nativeSteps.append("\(label)=\(r.0 == 0 ? "网络失败" : String(r.0))"
                + "[\(names)]")
        }
        let headers = ["User-Agent": Self.qrUA,
                       "Referer": "https://credit.gamesafe.qq.com/"]
        // extract_qq_from_url 先于 session（exe 顺序）
        var qq = ""
        for pattern in ["[?&]uin=o?(\\d+)", "[?&]clientuin=o?(\\d+)",
                        "[?&]puin=o?(\\d+)", "[?&]qq=(\\d+)"] {
            if let re = try? NSRegularExpression(pattern: pattern),
               let m = re.firstMatch(
                   in: redirect,
                   range: NSRange(redirect.startIndex..., in: redirect)),
               let r = Range(m.range(at: 1), in: redirect) {
                qq = String(redirect[r]); break
            }
        }
        if qq.isEmpty {
            qq = ["superuin", "pt2gguin", "uin", "p_uin", "clientuin"]
                .map { cookie($0).filter { $0.isNumber } }
                .first { !$0.isEmpty } ?? ""
        }
        nativeSteps.append("罐[" + jarProvider().map { ($0.name.hasPrefix("ptnick_") ? "ptnick_***" : $0.name) + "@" + $0.domain }
            .joined(separator: ",") + "]")
        let cleanRedirect = redirect.replacingOccurrences(of: "\\", with: "")
        // 92 版真机：pskey 在 redirect 前用 superkey 全返回腾讯网首页
        // 无 Set-Cookie，jump 回码 5；pay 段第一跳 redirect(check_sig)
        // 却下发了 skey/p_skey@qq.com+gamesafe。故先 redirect 拿 skey，
        // 再 pskey，loginKey 候选 skey>superkey>supertoken>clientkey
        // 逐个试第一域，收到 p_skey 的那个为准（exe 顺序 pskey 先，
        // 但 exe 的 superkey 在 requests 罐里未被合并头截断；我们先
        // redirect 不丢步，pskey/jump 都还在）。
        if !cleanRedirect.isEmpty {
            step("redirect", await get(cleanRedirect, headers, true))
        }
        if qq.isEmpty {
            qq = ["superuin", "pt2gguin", "uin", "p_uin", "clientuin"]
                .map { cookie($0).filter { $0.isNumber } }
                .first { !$0.isEmpty } ?? ""
        }
        let candidates = ["skey", "superkey", "supertoken", "clientkey"]
            .filter { !cookie($0).isEmpty }
        nativeSteps.append("qq=\(qq.isEmpty ? "无" : "有") 候选key="
            + (candidates.isEmpty ? "无" : candidates.joined(separator: "/"))
            + " superkey长\(cookie("superkey").count)"
            + " skey长\(cookie("skey").count)"
            + " supertoken长\(cookie("supertoken").count)")
        // clientuin 只记格式不记值：纯数字几位 / 有无 o 前缀
        let uinFmt = qq.isEmpty ? "空"
            : (qq.allSatisfy { $0.isNumber } ? "纯数字\(qq.count)位"
               : "非纯数字\(qq.count)位")
        if let probe = URL(string: "https://ssl.ptlogin2.qq.com/pt_get_pskey") {
            let names = Self.jarHeader(jarProvider(), url: probe)
                .split(separator: ";").map {
                    $0.split(separator: "=").first?
                        .trimmingCharacters(in: .whitespaces) ?? ""
                }.filter { !$0.isEmpty }
            nativeSteps.append("clientuin格式=\(uinFmt) pskey/jump请求Cookie名=["
                + names.joined(separator: ",") + "]")
        }
        if !qq.isEmpty, !candidates.isEmpty {
            func pskeyURL(_ domain: String, _ key: String) -> String {
                var u = "https://ssl.ptlogin2.qq.com/pt_get_pskey?clientuin=" + qq
                    + "&clientkey=" + Self.pctEncode(key)
                    + "&domain=" + domain
                    + "&appid=536014610&daid=231&pt_aid=536014610&pt_3rd_aid=0"
                if !cookie("pt_local_token").isEmpty {
                    u += "&pt_local_tk=" + cookie("pt_local_token")
                }
                return u
            }
            var winKey = ""
            for name in candidates {
                let r = await get(pskeyURL("credit.gamesafe.qq.com",
                                           cookie(name)), headers, true)
                step("pskey credit.gamesafe(\(name))", r)
                if r.2.contains(where: { $0.hasPrefix("p_skey@") }) {
                    winKey = cookie(name); break
                }
            }
            if winKey.isEmpty { winKey = cookie(candidates[0]) }
            for domain in ["gamesafe.qq.com", "qq.com"] {
                step("pskey \(domain)", await get(pskeyURL(domain, winKey),
                                                   headers, true))
            }
            let jump = "https://ssl.ptlogin2.qq.com/jump?clientuin=" + qq
                + "&clientkey=" + Self.pctEncode(winKey)
                + "&u1=" + Self.pctEncode(Self.qrU1)
                + "&pt_3rd_aid=0&ptopt=1&style=8&has_onekey=1"
            let jr = await get(jump, headers, false)
            let jtext = Self.decodePtuiData(jr.1)
            let jcode = ["ptui_qlogin_CB\\s*\\(\\s*'([^']*)'",
                         "ptuiCB\\s*\\(\\s*'([^']*)'"].compactMap { pat -> String? in
                guard let re = try? NSRegularExpression(pattern: pat),
                      let m = re.firstMatch(
                          in: jtext,
                          range: NSRange(jtext.startIndex..., in: jtext)),
                      let r = Range(m.range(at: 1), in: jtext)
                else { return nil }
                return String(jtext[r])
            }.first ?? "无回调"
            nativeSteps.append("jump gamesafe=\(jr.0)/\(jcode)["
                + (jr.2.isEmpty ? "无" : jr.2.joined(separator: ",")) + "]")
        }
        for u in [Self.qrU1,
                  "https://credit.gamesafe.qq.com/static/gamecredit/index.htm"] {
            step("credit页", await get(u, headers, true))
        }
        // finalize_pay_session：redirect/信用分两页去重后加 pay 两页
        var payURLs: [String] = []
        for u in [cleanRedirect, Self.qrU1,
                  "https://credit.gamesafe.qq.com/static/gamecredit/index.htm",
                  "https://my.pay.qq.com/account/index.shtml",
                  "https://pay.qq.com/"]
        where !u.isEmpty && !payURLs.contains(u) { payURLs.append(u) }
        for u in payURLs {
            step("pay段", await get(u, headers, true))
        }
        nativeJar = jarProvider()
        let byName = Self.jarExport(nativeJar)
        // 不 invalidate：gc 段复用同一 session/storage，换完由它关
        await MainActor.run { [weak self] in
            guard let self else { return }
            self.creditCookies = byName
            self.finishLogin()
        }
    }

    // 游戏中心单独扫码收尾：跟 check_sig redirect（系统罐每跳收），
    // 再打开 youxi/w/static 三页补收 gamecenter 域 p_skey/pt4_token，
    // jarExport 存 gc_。诊断精简：每步状态+Set-Cookie 名字@域名，
    // 最后 gc 拿到没。每请求 8 秒限时（get 里已设），全程最多 4 请求。
    private func finalizeGameCenterNativeLogin(
        session: URLSession, jarProvider: () -> [JarCookie],
        redirect: String,
        get: (String, [String: String], Bool) async -> (Int, Data, [String], String)
    ) async {
        let headers = ["User-Agent": Self.qrUA,
                       "Referer": "https://youxi.gamecenter.qq.com/"]
        func step(_ label: String, _ r: (Int, Data, [String], String)) {
            let names = r.2.filter { $0.hasPrefix("p_skey@")
                || $0.hasPrefix("pt4_token@") || $0.hasPrefix("skey@")
                || $0.hasPrefix("uin@") || $0.hasPrefix("p_uin@") }
            nativeSteps.append("\(label)=\(r.0 == 0 ? "网络失败" : String(r.0))"
                + "[\(names.isEmpty ? "无" : names.joined(separator: ","))]")
        }
        let cleanRedirect = redirect.replacingOccurrences(of: "\\", with: "")
        if !cleanRedirect.isEmpty {
            step("redirect", await get(cleanRedirect, headers, true))
        }
        for (label, u) in [("youxi", "https://youxi.gamecenter.qq.com/"),
                           ("w", "https://w.gamecenter.qq.com/"),
                           ("static", "https://static.gamecenter.qq.com/")]
        where Self.jarExport(jarProvider())["gc_p_skey"] == nil {
            step(label, await get(u, headers, true))
        }
        // 还没 gc：这次登录 key 是游戏 appid 下发的，再试 pskey/jump
        // 换 gamecenter 域（参数 appid/daid 与扫码一致 21000501/8）
        if Self.jarExport(jarProvider())["gc_p_skey"] == nil {
            func cookie(_ name: String) -> String {
                Self.jarValue(jarProvider(), name)
            }
            var qq = ""
            for pattern in ["[?&]uin=o?(\\d+)", "[?&]clientuin=o?(\\d+)"] {
                if let re = try? NSRegularExpression(pattern: pattern),
                   let m = re.firstMatch(
                       in: cleanRedirect,
                       range: NSRange(cleanRedirect.startIndex...,
                                      in: cleanRedirect)),
                   let r = Range(m.range(at: 1), in: cleanRedirect) {
                    qq = String(cleanRedirect[r]); break
                }
            }
            if qq.isEmpty {
                qq = ["superuin", "pt2gguin", "uin", "p_uin", "clientuin"]
                    .map { cookie($0).filter { $0.isNumber } }
                    .first { !$0.isEmpty } ?? ""
            }
            let candidates = ["skey", "superkey", "supertoken", "clientkey"]
                .filter { !cookie($0).isEmpty }
            nativeSteps.append("补换 qq=\(qq.isEmpty ? "无" : "有") 候选="
                + (candidates.isEmpty ? "无" : candidates.joined(separator: "/")))
            if !qq.isEmpty {
                for name in candidates
                where Self.jarExport(jarProvider())["gc_p_skey"] == nil {
                    let key = Self.pctEncode(cookie(name))
                    for domain in ["gamecenter.qq.com",
                                   "youxi.gamecenter.qq.com"] {
                        var u = "https://ssl.ptlogin2.qq.com/pt_get_pskey"
                            + "?clientuin=" + qq + "&clientkey=" + key
                            + "&domain=" + domain
                            + "&appid=21000501&daid=8&pt_aid=21000501"
                            + "&pt_3rd_aid=0"
                        if !cookie("pt_local_token").isEmpty {
                            u += "&pt_local_tk=" + cookie("pt_local_token")
                        }
                        step("pskey \(domain)(\(name))",
                             await get(u, headers, true))
                        if Self.jarExport(jarProvider())["gc_p_skey"] != nil {
                            break
                        }
                    }
                    if Self.jarExport(jarProvider())["gc_p_skey"] == nil {
                        let jump = "https://ssl.ptlogin2.qq.com/jump"
                            + "?clientuin=" + qq + "&clientkey=" + key
                            + "&u1=" + Self.pctEncode(
                                "https://youxi.gamecenter.qq.com/")
                            + "&pt_3rd_aid=0&ptopt=1&style=25&has_onekey=1"
                        let jr = await get(jump, headers, false)
                        let jtext = Self.decodePtuiData(jr.1)
                        var jcode = "无回调"
                        var jurl = ""
                        if let re = try? NSRegularExpression(
                            pattern: "ptuiCB\\s*\\(\\s*'([^']*)'\\s*,\\s*'[^']*'"
                                + "\\s*,\\s*'([^']*)'"),
                           let m = re.firstMatch(
                               in: jtext,
                               range: NSRange(jtext.startIndex...,
                                              in: jtext)) {
                            if let r = Range(m.range(at: 1), in: jtext) {
                                jcode = String(jtext[r])
                            }
                            if m.numberOfRanges > 2,
                               let r = Range(m.range(at: 2), in: jtext) {
                                jurl = String(jtext[r])
                                    .replacingOccurrences(of: "\\", with: "")
                            }
                        }
                        nativeSteps.append("jump youxi(\(name))=\(jr.0)/\(jcode)")
                        if jcode == "0", !jurl.isEmpty {
                            step("jump落点", await get(jurl, headers, true))
                        }
                        if Self.jarExport(jarProvider())["gc_p_skey"] == nil {
                            step("youxi再开", await get(
                                "https://youxi.gamecenter.qq.com/",
                                headers, true))
                        }
                    }
                }
            }
        }
        nativeJar = jarProvider()
        let byName = Self.jarExport(nativeJar)
        let got = byName["gc_p_skey"] != nil
        nativeSteps.append(got ? "gc_p_skey已拿到" : "没拿到gc_p_skey，罐里gamecenter名字=["
            + nativeJar.filter { $0.domain.contains("gamecenter") }
                .map { ($0.name.hasPrefix("ptnick_") ? "ptnick_***" : $0.name) + "@" + $0.domain }.joined(separator: ",") + "]")
        session.invalidateAndCancel()
        await MainActor.run { [weak self] in
            guard let self else { return }
            self.creditCookies = byName
            self.exchangeDiagnostic = (got
                ? "游戏中心凭证拿到了（gc_p_skey 已拿到），点同步游戏时间试"
                : "游戏扫码没拿到游戏中心凭证")
                + "。诊断：" + self.nativeSteps.joined(separator: "，")
            self.finishLogin()
        }
    }

    // MARK: - WKNavigationDelegate —— 关键：全部放行，不要白名单！

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // 白名单拦截 QQ 的跨域 iframe（ptlogin）正是二维码白屏的根因之一。
        if let url = navigationAction.request.url,
           let comp = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            for item in comp.queryItems ?? []
            where ["uin", "key", "pass_ticket", "exportkey",
                   "auth_session_id", "openid", "build_version"].contains(item.name) {
                if let v = item.value, !v.isEmpty { wxGameTicket[item.name] = v }
            }
        }
        if let scheme = navigationAction.request.url?.scheme?.lowercased(),
           !["http", "https", "about", "data", "blob"].contains(scheme) {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(.allow)
    }

    // target=_blank 的新窗口在当前 webview 打开，否则二维码页可能被拦成空白
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("[扫码登录] 加载失败: \(error.localizedDescription)")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("[扫码登录] 首次加载失败: \(error.localizedDescription)")
    }
}
