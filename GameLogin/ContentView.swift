import AudioToolbox
import SwiftUI
import UIKit
import UserNotifications

// QQ/微信信用分接口测试（独立测试版，不读正版游戏记录数据）
// 扫码一次存钥匙，各接口分开直测、互不兜底；
// 自动测每5分钟顺序测一遍，记录每个接口活多久。

enum CreditError: LocalizedError {
    case badText
    case expired(String)
    case network(String)
    var errorDescription: String? {
        switch self {
        case .badText: return "地址或钥匙不对"
        case .expired(let m): return m
        case .network(let m): return "网络失败（\(m)）"
        }
    }
}

// MARK: - 钥匙串（只存测试版自己的，QQ/微信分开）
enum TestKeyStore {
    private static let service = "com.kiko.gamelogin.creditapitest"

    static func save(_ cookie: String, account: String) {
        delete(account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(cookie.utf8),
            kSecAttrAccessible as String:
                kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func load(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item)
                == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - 分数解析（与正版同一套递归找分）
enum CreditParser {
    static func parseScore(_ data: Data) throws -> Int {
        guard let root = try? JSONSerialization.jsonObject(with: data) else {
            throw CreditError.expired("返回不是 JSON")
        }
        var named: [(score: Int, value: Int)] = []
        var fallback: [Int] = []
        collect(root, key: "", named: &named, fallback: &fallback)
        if let best = named.max(by: { $0.score < $1.score }) {
            return best.value
        }
        if let value = fallback.max() { return value }
        throw CreditError.expired("没找到信用分")
    }

    private static func collect(_ value: Any, key: String,
                                named: inout [(score: Int, value: Int)],
                                fallback: inout [Int]) {
        if let dict = value as? [String: Any] {
            for (k, v) in dict {
                collect(v, key: k, named: &named, fallback: &fallback)
            }
            return
        }
        if let array = value as? [Any] {
            for v in array {
                collect(v, key: key, named: &named, fallback: &fallback)
            }
            return
        }
        let lower = key.lowercased()
        var number: Double?
        if let n = value as? NSNumber,
           CFGetTypeID(n) != CFBooleanGetTypeID() {
            number = n.doubleValue
        } else if let text = value as? String {
            number = Double(text.trimmingCharacters(in: .whitespaces))
        }
        guard let number, number == number.rounded(),
              number >= 0, number <= 1200 else { return }
        let intValue = Int(number)
        let hasCredit = lower.contains("credit")
        let hasScore = lower.contains("score")
        if hasCredit || hasScore {
            var rank = 0
            if lower == "score" || lower == "credit_score"
                || lower == "creditscore" || lower == "credit" { rank = 10 }
            else if hasCredit && hasScore { rank = 8 }
            else if hasScore { rank = 6 }
            else { rank = 4 }
            named.append((rank, intValue))
        } else if !lower.contains("time"), !lower.contains("date"),
                  !lower.contains("id"), !lower.contains("count"),
                  !lower.contains("level"), !lower.contains("type"),
                  !lower.contains("code"), !lower.contains("ret"),
                  !lower.contains("status") {
            fallback.append(intValue)
        }
    }
}

// MARK: - 各接口直测（不兜底、不连带）
enum QQCreditFetcher {
    static let userAgent =
        "Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 "
        + "(KHTML, like Gecko) Chrome/116.1.3702.40 Safari/537.36"
    static let wxUserAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
        + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
        + "MicroMessenger/8.0.75 NetType/WIFI Language/zh_CN"

    static func gtk(cookie: String) -> Int? {
        let pairs = QQCreditWebSession.parseCookie(cookie)
        guard let key = pairs["p_skey"] ?? pairs["skey"], !key.isEmpty
        else { return nil }
        var hash = 5381
        for scalar in key.unicodeScalars {
            hash = (hash + (hash << 5) + Int(scalar.value)) & 0x7fffffff
        }
        return hash
    }

    private static func gamesafeHeader(cookie: String) -> String {
        let pairs = QQCreditWebSession.parseCookie(cookie)
        let keep = ["uin", "p_uin", "skey", "p_skey", "pt4_token",
                    "RK", "ptcz", "p_skey_forbid"]
        return keep.compactMap { n in pairs[n].map { "\(n)=\($0)" } }
            .joined(separator: "; ")
    }

    struct Outcome {
        var ok: Bool
        var text: String
    }

    private static func direct(urlString: String, cookieHeader: String,
                               referer: String,
                               ua: String = userAgent,
                               loginStatus: Bool = false,
                               detail: Bool = false) async -> Outcome {
        guard let url = URL(string: urlString) else {
            return Outcome(ok: false, text: "地址错")
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(ua, forHTTPHeaderField: "User-Agent")
        request.setValue(referer, forHTTPHeaderField: "Referer")
        request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        do {
            let (data, response) = try await URLSession.shared
                .data(for: request)
            let http = (response as? HTTPURLResponse)?.statusCode ?? 0
            if http != 200 {
                return Outcome(ok: false,
                               text: "失败 HTTP \(http)，钥匙可能过期")
            }
            if let root = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] {
                for key in ["err", "errcode", "code", "ret"] {
                    if let n = root[key] as? NSNumber, n.intValue != 0 {
                        let msg = ["msg", "message", "errmsg"]
                            .compactMap { root[$0] as? String }.first ?? ""
                        return Outcome(
                            ok: false,
                            text: "失败 \(key)=\(n.intValue)"
                                + (msg.isEmpty ? ""
                                   : " \(String(msg.prefix(60)))")
                                + "，钥匙可能过期")
                    }
                }
            }
            if loginStatus {
                return Outcome(ok: true,
                               text: "成功 登录态还在（无分数，只看登录态）")
            }
            if detail {
                return Outcome(ok: true,
                               text: Self.detailText(data))
            }
            let score = try CreditParser.parseScore(data)
            return Outcome(ok: true, text: "成功 信用分 \(score)")
        } catch let error as CreditError {
            return Outcome(ok: false,
                           text: "失败 \(error.localizedDescription)")
        } catch {
            return Outcome(ok: false,
                           text: "失败 网络（\(error.localizedDescription)）")
        }
    }

    // detail 返回：官方脚本只从它取 data.favorite_games，
    // 分数 creditData.score 走的是 query_common_credit，不是 detail。
    // 所以这里不报信用分，只列返回里分数相关字段名=值，真机核对。
    private static func detailText(_ data: Data) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] else {
            return "成功 detail活着（返回不是JSON对象）"
        }
        let body = (root["data"] as? [String: Any]) ?? root
        let games = (body["favorite_games"] as? [Any])?.count
        var fields: [String] = []
        collectScoreFields(body, path: "", into: &fields)
        var text = "成功 detail活着（无信用分，官方只用它取"
            + "favorite_games"
            + (games.map { "=\($0)个" } ?? "，返回里没这个字段")
            + "）"
        text += fields.isEmpty
            ? "；返回里没有score/credit/level/point字段"
            : "；相关字段：" + fields.prefix(12).joined(separator: ", ")
        return text
    }

    private static func collectScoreFields(_ value: Any, path: String,
                                           into fields: inout [String]) {
        if let dict = value as? [String: Any] {
            for (k, v) in dict.sorted(by: { $0.key < $1.key }) {
                if k == "favorite_games" { continue }
                collectScoreFields(v, path: path.isEmpty ? k
                                   : path + "." + k, into: &fields)
            }
            return
        }
        if let array = value as? [Any] {
            for v in array {
                collectScoreFields(v, path: path, into: &fields)
            }
            return
        }
        let lower = path.lowercased()
        guard lower.contains("score") || lower.contains("credit")
                || lower.contains("level") || lower.contains("point")
        else { return }
        if let n = value as? NSNumber,
           CFGetTypeID(n) != CFBooleanGetTypeID() {
            fields.append("\(path)=\(n.stringValue)")
        } else if let t = value as? String, t.count <= 20 {
            fields.append("\(path)=\(t)")
        }
    }

    // QQ A/B/C
    static func testA(cookie: String) async -> Outcome {
        guard let gtk = gtk(cookie: cookie) else {
            return Outcome(ok: false, text: "失败 钥匙里没有 p_skey/skey")
        }
        return await direct(
            urlString: "https://gamesafe.qq.com/api/qq/proxy/"
                + "query_common_credit?g_tk=\(gtk)",
            cookieHeader: gamesafeHeader(cookie: cookie),
            referer: "https://credit.gamesafe.qq.com/")
    }

    static func testB(cookie: String) async -> Outcome {
        guard let gtk = gtk(cookie: cookie) else {
            return Outcome(ok: false, text: "失败 钥匙里没有 p_skey/skey")
        }
        return await direct(
            urlString: "https://credit.gamesafe.qq.com/api/"
                + "query_game_credit?query_type=1&appid=10000&g_tk=\(gtk)",
            cookieHeader: gamesafeHeader(cookie: cookie),
            referer: "https://credit.gamesafe.qq.com/")
    }

    static func testC(cookie: String) async -> Outcome {
        var urlString =
            "https://gamecredit.qq.com/api/qq/proxy/query_common_credit"
        if let gtk = gtk(cookie: cookie) { urlString += "?g_tk=\(gtk)" }
        return await direct(urlString: urlString, cookieHeader: cookie,
                            referer: "https://gamecredit.qq.com/")
    }

    static func testCRefreshed(cookie: String) async -> Outcome {
        let web = QQCreditWebSession(seedCookie: cookie)
        defer { web.cancel() }
        do {
            try await web.refreshGameCreditSession()
        } catch {
            return Outcome(ok: false,
                           text: "换新会话失败 \(error.localizedDescription)")
        }
        let outcome = await testC(cookie: web.cookieString())
        return Outcome(ok: outcome.ok,
                       text: "换新会话后测C：" + outcome.text)
    }

    // 微信：代码里实际用的查分接口就这一个真名
    // credit.gamesafe.qq.com/cgi-bin/wx/query_common_credit
    static func testWX1(cookie: String) async -> Outcome {
        await direct(
            urlString: "https://credit.gamesafe.qq.com"
                + "/cgi-bin/wx/query_common_credit",
            cookieHeader: cookie,
            referer: "https://credit.gamesafe.qq.com/",
            ua: wxUserAgent)
    }

    // 电脑网页版 gamecredit 官方脚本核对（2026-12-27）：
    // /api/{qq|wx}/proxy/query_common_credit_detail，loginMode 只有 qq/wx，
    // 官方只从它取 data.favorite_games，不取分数（真机曾把别的字段误报成1分）；
    // /api/credit/login_status 无分数，只查登录态。
    static func testDetail(cookie: String, mode: String) async -> Outcome {
        await direct(
            urlString: "https://gamecredit.qq.com/api/\(mode)"
                + "/proxy/query_common_credit_detail",
            cookieHeader: cookie,
            referer: "https://gamecredit.qq.com/", detail: true)
    }

    static func testLoginStatus(cookie: String) async -> Outcome {
        await direct(
            urlString: "https://gamecredit.qq.com/api/credit/login_status",
            cookieHeader: cookie,
            referer: "https://gamecredit.qq.com/",
            loginStatus: true)
    }

    // 微信扫码后正版实际走的查分路：同一把钥匙调 C 接口
    static func testWX2(cookie: String) async -> Outcome {
        let outcome = await testC(cookie: cookie)
        return Outcome(ok: outcome.ok,
                       text: "正版扫码后走的C接口：" + outcome.text)
    }
}

// MARK: - 记录（持久化，不含 Cookie 值）
struct HistoryEntry: Codable, Identifiable {
    var id = UUID()
    var platform: String   // QQ / WX
    var iface: String      // A B C D WX1 WX2
    var time: Date
    var ok: Bool
    var text: String
    var auto: Bool
}

struct IfaceDef: Identifiable {
    var id: String
    var title: String
    var detail: String
    var autoTest: Bool   // 诊断 D 不进自动测
}

// 前台挂机时失效通知也弹横幅+响声（系统默认前台不展示）
final class NotifyPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotifyPresenter()
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler:
            @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}

struct ContentView: View {
    @State private var platform = "QQ"
    @State private var cookies: [String: String] = [:]
    @State private var scanTimes: [String: Date] = [:]
    @State private var history: [HistoryEntry] = []
    @State private var running: String?
    @State private var autoOn = false
    @State private var nextAuto: Date?
    @State private var status = ""
    @State private var now = Date()

    private let timer = Timer.publish(every: 15, on: .main,
                                      in: .common).autoconnect()

    private var ifaces: [IfaceDef] { ifaces(for: platform) }

    private func ifaces(for p: String) -> [IfaceDef] {
        if p == "QQ" {
            return [
                IfaceDef(id: "A", title: "A 接口",
                         detail: "gamesafe.qq.com\nquery_common_credit",
                         autoTest: true),
                IfaceDef(id: "B", title: "B 接口",
                         detail: "credit.gamesafe.qq.com\nquery_game_credit",
                         autoTest: true),
                IfaceDef(id: "C", title: "C 接口",
                         detail: "gamecredit.qq.com\nquery_common_credit",
                         autoTest: true),
                IfaceDef(id: "E", title: "E 电脑网页版",
                         detail: "gamecredit.qq.com\n"
                             + "api/qq/proxy/query_common_credit_detail",
                         autoTest: true),
                IfaceDef(id: "F", title: "F 电脑网页登录态",
                         detail: "gamecredit.qq.com\n"
                             + "api/credit/login_status（无分数，只看登录态）",
                         autoTest: true),
                IfaceDef(id: "D", title: "诊断（不是直测）",
                         detail: "换新会话后再测C", autoTest: false)
            ]
        }
        return [
            IfaceDef(id: "WX1", title: "微信接口1",
                     detail: "credit.gamesafe.qq.com\ncgi-bin/wx/query_common_credit",
                     autoTest: true),
            IfaceDef(id: "WX2", title: "微信接口2",
                     detail: "正版微信扫码后实际走的\n"
                         + "gamecredit.qq.com C接口",
                     autoTest: true),
            IfaceDef(id: "WX3", title: "微信接口3 电脑网页版",
                     detail: "gamecredit.qq.com\n"
                         + "api/wx/proxy/query_common_credit_detail",
                     autoTest: true),
            IfaceDef(id: "WX4", title: "微信接口4 电脑网页登录态",
                     detail: "gamecredit.qq.com\n"
                         + "api/credit/login_status（无分数，只看登录态）",
                     autoTest: true)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("信用分接口测试")
                    .font(.largeTitle.bold())
                Picker("平台", selection: $platform) {
                    Text("QQ").tag("QQ")
                    Text("微信").tag("WX")
                }
                .pickerStyle(.segmented)
                .onChange(of: platform) { _ in status = "" }

                scanCard
                autoCard

                ForEach(ifaces) { iface in
                    testCard(iface)
                }

                if !status.isEmpty {
                    Text(status).font(.body).foregroundColor(.secondary)
                }
            }
            .padding(20)
        }
        .onAppear {
            UNUserNotificationCenter.current().delegate =
                NotifyPresenter.shared
            load()
            UIApplication.shared.isIdleTimerDisabled = autoOn
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onReceive(timer) { tick in
            now = tick
            checkAuto()
        }
    }

    // MARK: 卡片
    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let scanTime = scanTimes[platform] {
                Text("\(platform == "QQ" ? "QQ" : "微信")已扫码："
                     + format(scanTime))
                    .font(.title3.bold())
                Text("距离扫码过了 \(elapsedText(from: scanTime))")
                    .font(.title3)
                Text("钥匙里的名字：\(cookieNames)")
                    .font(.footnote).foregroundColor(.secondary)
            } else {
                Text("\(platform == "QQ" ? "QQ" : "微信")还没扫码")
                    .font(.title3.bold())
            }
            Button { presentScan() } label: {
                Text(cookies[platform] == nil
                     ? "\(platform == "QQ" ? "QQ" : "微信")扫码"
                     : "重新扫码（换新钥匙，记录清零）")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(16)
        .background(Color.secondary.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var autoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $autoOn) {
                Text("自动测（每5分钟一轮）").font(.title3.bold())
            }
            .onChange(of: autoOn) { on in
                UIApplication.shared.isIdleTimerDisabled = on
                UserDefaults.standard.set(on, forKey: "autoOn")
                if on {
                    requestNotify()
                    nextAuto = Date()   // 开了立刻测一轮
                    status = "自动测已开，马上测第一轮。"
                } else {
                    nextAuto = nil
                    status = "自动测已关。"
                }
            }
            Text("QQ和微信两页一起测，顺序一个个测，切页不影响。某接口第一次失败就标记失效、不再测它，其他继续；失效时会发通知并响一声、震一下。")
                .font(.body).foregroundColor(.secondary)
            Text("测的时候保持测试版打开、别划掉，iOS后台不保证自动测。插电挂着测，自动测开着时屏幕会常亮。")
                .font(.body.bold()).foregroundColor(.orange)
            if autoOn, let nextAuto {
                Text("下一轮：\(format(nextAuto))")
                    .font(.body).foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func entries(_ iface: String,
                         on p: String? = nil) -> [HistoryEntry] {
        let p = p ?? platform
        guard let scanTime = scanTimes[p] else { return [] }
        return history.filter {
            $0.platform == p && $0.iface == iface
                && $0.time >= scanTime
        }.sorted { $0.time < $1.time }
    }

    private func testCard(_ iface: IfaceDef) -> some View {
        let list = entries(iface.id)
        let last = list.last
        let lastOK = list.last(where: { $0.ok })
        let firstFail = list.first(where: { !$0.ok })
        return VStack(alignment: .leading, spacing: 6) {
            Text(iface.title).font(.title2.bold())
            Text(iface.detail).font(.body).foregroundColor(.secondary)
            if let scanTime = scanTimes[platform] {
                Text("扫码时间：\(format(scanTime))")
                    .font(.body).foregroundColor(.secondary)
            }
            if let last {
                Text(last.text)
                    .font(.title3.bold())
                    .foregroundColor(last.ok ? .green : .red)
                Text("上次测试：\(format(last.time))"
                     + (last.auto ? "（自动）" : "（手动）"))
                    .font(.body).foregroundColor(.secondary)
            } else {
                Text("还没测").font(.body).foregroundColor(.secondary)
            }
            if let lastOK, let scanTime = scanTimes[platform] {
                Text("最后一次成功：\(format(lastOK.time))")
                    .font(.body)
                Text("已活多久：\(durationText(scanTime, lastOK.time))")
                    .font(.body.bold())
            }
            if let firstFail {
                Text("第一次失败：\(format(firstFail.time))，已失效"
                     + (iface.autoTest ? "，自动测不再测它" : ""))
                    .font(.body.bold()).foregroundColor(.red)
            } else if last != nil {
                Text("当前状态：还活着").font(.body).foregroundColor(.green)
            }
            Button { run(iface.id, auto: false) } label: {
                HStack {
                    if running == iface.id { ProgressView() }
                    Text(running == iface.id
                         ? "测试中…" : "手动测\(iface.title)")
                        .font(.title3.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .disabled(cookies[platform] == nil || running != nil)
        }
        .padding(16)
        .background(Color.secondary.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: 工具
    private var cookieNames: String {
        guard let cookie = cookies[platform] else { return "无" }
        let names = QQCreditWebSession.parseCookie(cookie).keys
            .map { $0.hasPrefix("ptnick_") ? "ptnick_***" : $0 }.sorted()
        return names.isEmpty ? "无" : names.joined(separator: ", ")
    }

    private func format(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm:ss"
        return f.string(from: date)
    }

    private func durationText(_ from: Date, _ to: Date) -> String {
        let seconds = max(0, Int(to.timeIntervalSince(from)))
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 { return "\(h)小时\(m)分钟" }
        if m > 0 { return "\(m)分钟\(s)秒" }
        return "\(s)秒"
    }

    private func elapsedText(from start: Date) -> String {
        durationText(start, now)
    }

    private func load() {
        for p in ["QQ", "WX"] {
            if let c = TestKeyStore.load(account: p.lowercased() + "-cookie") {
                cookies[p] = c
            }
            if let t = UserDefaults.standard
                .object(forKey: p + "ScanTime") as? Date {
                scanTimes[p] = t
            }
        }
        if let data = UserDefaults.standard.data(forKey: "history"),
           let decoded = try? JSONDecoder()
            .decode([HistoryEntry].self, from: data) {
            history = decoded
        }
        autoOn = UserDefaults.standard.bool(forKey: "autoOn")
        if autoOn { nextAuto = Date().addingTimeInterval(300) }
        now = Date()
    }

    private func saveHistory() {
        if history.count > 1000 {
            history = Array(history.suffix(1000))
        }
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: "history")
        }
    }

    private func requestNotify() {
        // 权限被拒不影响测：前台提示音+震动照样响
        UNUserNotificationCenter.current().delegate =
            NotifyPresenter.shared
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func notifyDead(_ iface: IfaceDef, on p: String) {
        let content = UNMutableNotificationContent()
        content.title = "信用分接口失效"
        content.body = "\(p == "QQ" ? "QQ" : "微信")"
            + "\(iface.title)第一次失败，已标记失效。"
        content.sound = UNNotificationSound.default
        let request = UNNotificationRequest(
            identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
        // 前台挂机也听得见：系统提示音+震动（通知权限被拒也响）
        AudioServicesPlaySystemSound(1007)   // 系统提示音
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    private func presentScan() {
        let target = platform
        let vc = CreditLoginViewController(
            platform: target == "QQ" ? .qq : .wx)
        vc.modalPresentationStyle = .fullScreen
        vc.onLoginSuccess = { newCookie, _ in
            DispatchQueue.main.async {
                TestKeyStore.save(newCookie,
                                  account: target.lowercased() + "-cookie")
                cookies[target] = newCookie
                scanTimes[target] = Date()
                now = Date()
                history.removeAll { $0.platform == target }
                saveHistory()
                UserDefaults.standard.set(scanTimes[target],
                                          forKey: target + "ScanTime")
                status = "扫码成功，钥匙已存。开自动测，"
                    + "或把每个接口手动点一次截图。"
                UINotificationFeedbackGenerator()
                    .notificationOccurred(.success)
            }
        }
        guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene }).first,
              let root = scene.windows.first(where: { $0.isKeyWindow })?
                .rootViewController
                ?? scene.windows.first?.rootViewController else { return }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        top.present(vc, animated: true)
    }

    private func checkAuto() {
        guard autoOn, running == nil,
              let nextAuto, now >= nextAuto else { return }
        self.nextAuto = now.addingTimeInterval(300)
        // QQ 和微信两页一起测：顺序一个个，不并发，切页不影响
        var targets: [(platform: String, iface: IfaceDef)] = []
        for p in ["QQ", "WX"] where cookies[p] != nil {
            for iface in ifaces(for: p) where iface.autoTest
                && entries(iface.id, on: p)
                    .first(where: { !$0.ok }) == nil {
                targets.append((platform: p, iface: iface))
            }
        }
        guard !targets.isEmpty else {
            status = "两页接口都已失效或没扫码，自动测没得测。重新扫码再开。"
            return
        }
        Task { @MainActor in
            for target in targets {
                await runOne(target.iface.id, auto: true,
                             on: target.platform)
            }
        }
    }

    private func run(_ id: String, auto: Bool) {
        guard running == nil else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task { @MainActor in await runOne(id, auto: auto, on: platform) }
    }

    @MainActor
    private func runOne(_ id: String, auto: Bool,
                        on p: String) async {
        guard let cookie = cookies[p], running == nil else { return }
        running = id
        let outcome: QQCreditFetcher.Outcome
        switch id {
        case "A": outcome = await QQCreditFetcher.testA(cookie: cookie)
        case "B": outcome = await QQCreditFetcher.testB(cookie: cookie)
        case "C": outcome = await QQCreditFetcher.testC(cookie: cookie)
        case "WX1":
            outcome = await QQCreditFetcher.testWX1(cookie: cookie)
        case "WX2":
            outcome = await QQCreditFetcher.testWX2(cookie: cookie)
        case "E":
            outcome = await QQCreditFetcher.testDetail(cookie: cookie,
                                                       mode: "qq")
        case "WX3":
            outcome = await QQCreditFetcher.testDetail(cookie: cookie,
                                                       mode: "wx")
        case "F", "WX4":
            outcome = await QQCreditFetcher.testLoginStatus(cookie: cookie)
        default:
            outcome = await QQCreditFetcher.testCRefreshed(cookie: cookie)
        }
        let wasAlive = entries(id, on: p).first(where: { !$0.ok }) == nil
        history.append(HistoryEntry(
            platform: p, iface: id, time: Date(),
            ok: outcome.ok, text: outcome.text, auto: auto))
        saveHistory()
        running = nil
        now = Date()
        if !outcome.ok && wasAlive,
           let iface = ifaces(for: p).first(where: { $0.id == id }) {
            notifyDead(iface, on: p)
        }
        UINotificationFeedbackGenerator()
            .notificationOccurred(outcome.ok ? .success : .error)
    }
}

// QQ 登录 CK 换 gamecredit 会话：与官网登录中心一致，
// graph.qq.com/oauth2.0/authorize（client_id=102053620）拿 code ->
// gamecredit.qq.com/connect?code&appId&atype=QQ 发 gs_code/gs_id 会话。
// 手动逐跳跟随（每跳15秒、最多10跳），逐跳收集 Set-Cookie 并带已有 Cookie。
final class QQCreditWebSession: NSObject, URLSessionTaskDelegate {
    let config: URLSessionConfiguration
    private var session: URLSession!

    init(seedCookie: String? = nil) {
        config = URLSessionConfiguration.ephemeral
        config.httpCookieAcceptPolicy = .always
        config.timeoutIntervalForRequest = 15
        super.init()
        session = URLSession(configuration: config, delegate: self,
                             delegateQueue: nil)
        if let seedCookie {
            for (name, value) in Self.parseCookie(seedCookie)
            where !name.hasPrefix("gc_") {
                for domain in [".qq.com", "gamecredit.qq.com",
                               "graph.qq.com"] {
                    if let cookie = HTTPCookie(properties: [
                        .name: name, .value: value, .domain: domain,
                        .path: "/"
                    ]) {
                        config.httpCookieStorage?.setCookie(cookie)
                    }
                }
            }
        }
    }

    func cancel() { session.invalidateAndCancel() }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    static func parseCookie(_ cookie: String) -> [String: String] {
        var result: [String: String] = [:]
        for part in cookie.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1)
            guard kv.count == 2 else { continue }
            let name = kv[0].trimmingCharacters(in: .whitespaces)
            if !name.isEmpty { result[name] = String(kv[1]) }
        }
        return result
    }

    func cookieString() -> String {
        var seen = Set<String>()
        var pairs: [String] = []
        for cookie in (config.httpCookieStorage?.cookies ?? []).reversed()
        where seen.insert(cookie.name).inserted {
            pairs.append("\(cookie.name)=\(cookie.value)")
        }
        return pairs.reversed().joined(separator: "; ")
    }

    func cookieNames() -> String {
        let names = Set((config.httpCookieStorage?.cookies ?? []).map(\.name))
        return names.isEmpty ? "无" : names.map { $0.hasPrefix("ptnick_") ? "ptnick_***" : $0 }.sorted().joined(separator: ",")
    }

    func get(_ url: URL, referer: String? = nil) async throws
        -> (Data, HTTPURLResponse?) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(QQCreditFetcher.userAgent,
                         forHTTPHeaderField: "User-Agent")
        if let referer {
            request.setValue(referer, forHTTPHeaderField: "Referer")
        }
        do {
            let (data, response) = try await session.data(for: request)
            return (data, response as? HTTPURLResponse)
        } catch {
            throw CreditError.network(error.localizedDescription)
        }
    }

    func postForm(_ url: URL, fields: [String: String],
                  referer: String) async throws
        -> (Data, HTTPURLResponse?) {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue(QQCreditFetcher.userAgent,
                         forHTTPHeaderField: "User-Agent")
        request.setValue(referer, forHTTPHeaderField: "Referer")
        request.setValue("application/x-www-form-urlencoded",
                         forHTTPHeaderField: "Content-Type")
        let body = fields.map {
            "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? $0.value)"
        }.joined(separator: "&")
        request.httpBody = body.data(using: .utf8)
        do {
            let (data, response) = try await session.data(for: request)
            return (data, response as? HTTPURLResponse)
        } catch {
            throw CreditError.network(error.localizedDescription)
        }
    }

    // 逐跳跟随跳转链收集 Cookie；跳到 gamecredit 域且非登录回调就停。
    // 返回最后一跳的响应数据和地址。
    @discardableResult
    func followChain(from start: URL) async throws -> (Data, URL) {
        var next: URL? = start
        var referer = "https://xui.ptlogin2.qq.com/"
        var lastData = Data()
        var lastURL = start
        var hops = 0
        while let url = next, hops < 10 {
            hops += 1
            let (data, response) = try await get(url, referer: referer)
            lastData = data
            lastURL = url
            referer = url.absoluteString
            if let http = response,
               (300..<400).contains(http.statusCode),
               let location = http.value(forHTTPHeaderField: "Location"),
               let resolved = URL(string: location, relativeTo: url) {
                next = resolved.absoluteURL
                if next?.host == "gamecredit.qq.com",
                   !(next?.path.contains("login-ui") ?? false),
                   !(next?.absoluteString.contains("code=") ?? false) {
                    // 已跳回 gamecredit 站内，会话 cookie 已发，停
                    let (d, _) = try await get(next!, referer: referer)
                    return (d, next!)
                }
            } else {
                next = nil
            }
        }
        return (lastData, lastURL)
    }

    // 拿 skey 走 graph 授权换 gamecredit 会话（gs_code/gs_id）
    func refreshGameCreditSession() async throws {
        var comps = URLComponents(
            string: "https://graph.qq.com/oauth2.0/authorize")
        comps?.queryItems = [
            URLQueryItem(name: "state",
                         value: "qqconnect_\(Int(Date().timeIntervalSince1970))"),
            URLQueryItem(name: "client_id", value: "102053620"),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "all"),
            URLQueryItem(
                name: "redirect_uri",
                value: "https://gamecredit.qq.com/login-ui/index.html"
                    + "?cPageName=middle&type=QQ"
                    + "&backUrl=https%3A%2F%2Fgamecredit.qq.com%2F"
                    + "&appId=102053620")
        ]
        guard let authURL = comps?.url else { throw CreditError.badText }
        let state = comps?.queryItems?.first(where: { $0.name == "state" })?.value ?? ""
        func codeIn(_ url: URL) -> String? {
            URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "code" })?.value
        }
        var next: URL? = authURL
        var referer = "https://gamecredit.qq.com/"
        var code: String?
        var lastURL = authURL
        var lastStatus = 0
        var hops = 0
        while let url = next, hops < 10, code == nil {
            hops += 1
            if let found = codeIn(url), !found.isEmpty { code = found; break }
            let (_, response) = try await get(url, referer: referer)
            lastURL = url
            lastStatus = response?.statusCode ?? 0
            referer = url.absoluteString
            if let http = response,
               (300..<400).contains(http.statusCode),
               let location = http.value(forHTTPHeaderField: "Location"),
               let resolved = URL(string: location, relativeTo: url) {
                next = resolved.absoluteURL
            } else {
                next = nil
            }
        }
        if code == nil, let url = next { code = codeIn(url) }
        // 首次授权停在同意页：POST 同意后可能再跳 /oauth2.0/show，
        // 跟随跳转、解析页面表单隐藏字段再提交，最多三轮。
        var diag = ""
        if code == nil || code!.isEmpty {
            var fields: [String: String] = [
                "response_type": "code",
                "client_id": "102053620",
                "redirect_uri": "https://gamecredit.qq.com/login-ui/index.html?cPageName=middle&type=QQ",
                "scope": "all",
                "state": state,
                "src": "1",
                "switch": "",
                "from_ptlogin": "1",
                "ptlang": "2052",
                "confirm": "1"
            ]
            var postURL = URL(string: "https://graph.qq.com/oauth2.0/authorize")!
            var postReferer = lastURL.absoluteString
            for round in 0..<3 {
                let (data, response) = try await postForm(
                    postURL, fields: fields, referer: postReferer)
                lastStatus = response?.statusCode ?? 0
                var pageData = data
                var pageURL = postURL
                if let http = response,
                   (300..<400).contains(http.statusCode),
                   let location = http.value(forHTTPHeaderField: "Location"),
                   let resolved = URL(string: location, relativeTo: postURL) {
                    let target = resolved.absoluteURL
                    lastURL = target
                    if let found = codeIn(target), !found.isEmpty {
                        code = found; break
                    }
                    // 跟随跳转链读页面
                    var hop: URL? = target
                    var ref = postURL.absoluteString
                    var hops = 0
                    while let u = hop, hops < 6 {
                        hops += 1
                        if let found = codeIn(u), !found.isEmpty {
                            code = found; hop = nil; break
                        }
                        let (d, r) = try await get(u, referer: ref)
                        pageData = d; pageURL = u; lastURL = u
                        lastStatus = r?.statusCode ?? 0
                        ref = u.absoluteString
                        if let h = r, (300..<400).contains(h.statusCode),
                           let loc = h.value(forHTTPHeaderField: "Location"),
                           let res = URL(string: loc, relativeTo: u) {
                            hop = res.absoluteURL
                        } else { hop = nil }
                    }
                    if code != nil && !code!.isEmpty { break }
                }
                // 解析表单隐藏字段
                let html = String(data: pageData, encoding: .utf8) ?? ""
                var formFields: [String: String] = [:]
                if let re = try? NSRegularExpression(
                    pattern: "<input[^>]*name=[\"']([^\"']+)[\"'][^>]*value=[\"']([^\"']*)[\"']",
                    options: [.caseInsensitive]) {
                    let ns = html as NSString
                    for m in re.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
                        formFields[ns.substring(with: m.range(at: 1))] =
                            ns.substring(with: m.range(at: 2))
                    }
                }
                diag = "第\(round + 1)轮停\(pageURL.host ?? "")\(pageURL.path) HTTP\(lastStatus) 表单字段:\(formFields.keys.sorted().joined(separator: ","))"
                if formFields.isEmpty { break }
                for (k, v) in fields where formFields[k] == nil {
                    formFields[k] = v
                }
                fields = formFields
                if let re = try? NSRegularExpression(
                    pattern: "<form[^>]*action=[\"']([^\"']+)[\"']",
                    options: [.caseInsensitive]),
                   let m = re.firstMatch(in: html, range: NSRange(location: 0, length: (html as NSString).length)),
                   let action = URL(string: (html as NSString).substring(with: m.range(at: 1)), relativeTo: pageURL) {
                    postURL = action.absoluteURL
                }
                postReferer = pageURL.absoluteString
            }
        }
        guard let code, !code.isEmpty else {
            throw CreditError.expired(
                "QQ授权没拿到code，\(diag)")
        }
        var connect = URLComponents(string: "https://gamecredit.qq.com/connect")
        connect?.queryItems = [
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "appId", value: "102053620"),
            URLQueryItem(name: "atype", value: "QQ")
        ]
        guard let connectURL = connect?.url else { throw CreditError.badText }
        let (data, response) = try await get(
            connectURL, referer: "https://gamecredit.qq.com/login-ui/index.html")
        if let http = response, http.statusCode != 200 {
            throw CreditError.expired(
                "gamecredit换会话 HTTP \(http.statusCode)，Cookie："
                + cookieNames())
        }
        if let root = try? JSONSerialization.jsonObject(with: data)
            as? [String: Any],
           let ret = (root["ret"] as? NSNumber)?.intValue, ret != 0 {
            throw CreditError.expired(
                "gamecredit换会话 ret=\(ret)，Cookie：" + cookieNames())
        }
        guard cookieString().contains("gs_code=") else {
            throw CreditError.expired(
                "gamecredit没发会话gs_code，Cookie：" + cookieNames())
        }
    }

    static var authorizeURL: URL {
        var comps = URLComponents(
            string: "https://graph.qq.com/oauth2.0/authorize")
        comps?.queryItems = [
            URLQueryItem(name: "state",
                         value: "qqconnect_\(Int(Date().timeIntervalSince1970))"),
            URLQueryItem(name: "client_id", value: "102053620"),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "all"),
            URLQueryItem(
                name: "redirect_uri",
                value: "https://gamecredit.qq.com/login-ui/index.html"
                    + "?cPageName=middle&type=QQ"
                    + "&backUrl=https%3A%2F%2Fgamecredit.qq.com%2F"
                    + "&appId=102053620")
        ]
        return comps!.url!
    }

    // 授权页拿到 code 后换 gamecredit 会话，返回完整 Cookie
    func exchangeCode(_ code: String) async throws -> String {
        var connect = URLComponents(string: "https://gamecredit.qq.com/connect")
        connect?.queryItems = [
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "appId", value: "102053620"),
            URLQueryItem(name: "atype", value: "QQ")
        ]
        guard let connectURL = connect?.url else { throw CreditError.badText }
        let (data, response) = try await get(
            connectURL, referer: "https://gamecredit.qq.com/login-ui/index.html")
        if let http = response, http.statusCode != 200 {
            throw CreditError.expired(
                "gamecredit换会话 HTTP \(http.statusCode)")
        }
        if let root = try? JSONSerialization.jsonObject(with: data)
            as? [String: Any],
           let ret = (root["ret"] as? NSNumber)?.intValue, ret != 0 {
            throw CreditError.expired("gamecredit换会话 ret=\(ret)")
        }
        guard cookieString().contains("gs_code=") else {
            throw CreditError.expired("gamecredit没发会话gs_code")
        }
        return cookieString()
    }
}
