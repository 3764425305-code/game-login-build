import SwiftUI
import UserNotifications
import Security

struct WoolItem: Codable, Identifiable, Hashable {
    let tid: String
    let title: String
    let time: String
    let hasLink: Bool
    let hasQr: Bool
    var id: String { tid }
    var date: Date? { WoolDate.parse(time) }
    var originalURL: URL { URL(string: "https://www.51kanong.com/xyk-\(tid)-1.htm")! }
}

enum WoolDate {
    private static let isoFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
    private static let display: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM-dd HH:mm"
        return f
    }()
    static func parse(_ s: String) -> Date? {
        isoFraction.date(from: s) ?? iso.date(from: s)
    }
    static func text(_ date: Date?) -> String {
        guard let date else { return "" }
        let secs = Int(Date().timeIntervalSince(date))
        if secs < 60 { return "刚刚" }
        if secs < 3600 { return "\(secs / 60)分钟前" }
        if secs < 86400 { return "\(secs / 3600)小时前" }
        return display.string(from: date)
    }
}

private struct PushedResponse: Codable { let items: [WoolItem] }

/// 轻量网络：小内存缓存、不落盘，避免 URLSession.shared 默认缓存常驻吃内存（容器防被杀）
enum WoolNet {
    static let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.urlCache = URLCache(memoryCapacity: 2 * 1024 * 1024, diskCapacity: 0)
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: cfg)
    }()
    static func releaseMemory() {
        session.configuration.urlCache?.removeAllCachedResponses()
    }
}

/// 本地持久保存：列表/已看/收藏存文件，关 App 重开还在，断网能看。
/// 上限：列表最近 600 条；详情见 DetailCache（200 条）；总量超约 8MB 自动清最旧。
enum WoolStorage {
    static let maxItems = 600
    static let maxBytes = 8 * 1024 * 1024
    static var dir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("wool", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    static func file(_ name: String) -> URL { dir.appendingPathComponent(name) }
    static func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: file(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    static func save<T: Encodable>(_ value: T, _ name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        let url = file(name)
        DispatchQueue.global(qos: .utility).async {
            try? data.write(to: url, options: .atomic)
        }
    }
    static func usageBytes() -> Int {
        let fm = FileManager.default
        guard let en = fm.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total = 0
        for case let f as URL in en {
            total += (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        }
        return total
    }
    struct Marks: Codable { var read: [String] = []; var fav: [String] = [] }
    static func loadMarks() -> Marks { load(Marks.self, "marks.json") ?? Marks() }
    static func saveMarks(read: Set<String>, fav: Set<String>) {
        // 已看只留最近 2000 个，收藏全留
        save(Marks(read: Array(read.suffix(2000)), fav: Array(fav)), "marks.json")
    }
}


@MainActor
final class WoolStore: ObservableObject {
    @Published var items: [WoolItem] = []
    @Published var newTids: Set<String> = []
    @Published var loading = false
    @Published var errorText: String?
    @Published var lastUpdated: Date?
    @Published var highlights: [String: WoolHighlight] = [:]
    @Published var bankTids: Set<String> = []
    @Published var gameTids: Set<String> = []
    @Published var timeTexts: [String: String] = [:]
    @Published var authors: [String: String] = [:]
    @Published var toastText: String?
    @Published var readTids: Set<String> = []
    @Published var favTids: Set<String> = []
    // 羊毛助手数据源（与卡农并行，卡农现有推送/评论/回复通知不动）
    @Published var assistantItems: [AssistantItem] = []
    @Published var assistantGeneratedAt = ""
    @Published var assistantFetchedAt: Date?
    @Published var newAssistantIds: Set<String> = []
    /// 跨源去重预计算结果：隐藏的羊毛条目 / 合并徽标的卡农帖 / 合并带官方入口的卡农帖
    @Published var hiddenAssistantIds: Set<String> = []
    @Published var mergedKanongTids: Set<String> = []
    @Published var mergedOfficialTids: Set<String> = []
    private var assistantMaxId = ""
    private var assistantSeenIds: Set<String> = []
    private var assistantLoaded = false
    private var assistantBusy = false
    private var dedupToken = 0
    private var toastToken = 0

    /// key：卡农用 tid，羊毛助手用 a-<id>
    func markRead(_ tid: String) {
        if tid.hasPrefix("a-") { newAssistantIds.remove(String(tid.dropFirst(2))) }
        guard !readTids.contains(tid) else { return }
        readTids.insert(tid)
        newTids.remove(tid)
        WoolStorage.saveMarks(read: readTids, fav: favTids)
    }
    /// 手动清除：days=nil 清全部；7/30 只清多少天前的（收藏不清）
    func clearSaved(days: Int?) {
        guard let days else {
            DetailCache.clearAll()
            AssistantFeed.clearCacheFile()
            UserDefaults.standard.removeObject(forKey: "assistantFetchedAt")
            items = []; newTids = []; readTids = []; favTids = []
            highlights = [:]; timeTexts = [:]; authors = [:]
            bankTids = []; gameTids = []
            lastUpdated = nil
            assistantItems = []; assistantGeneratedAt = ""; assistantFetchedAt = nil
            assistantMaxId = ""; assistantSeenIds = []; newAssistantIds = []
            hiddenAssistantIds = []; mergedKanongTids = []; mergedOfficialTids = []
            return
        }
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        let kept = items.filter { favTids.contains($0.tid) || ($0.date ?? .distantFuture) >= cutoff }
        items = kept
        let c = precompute(kept)
        highlights = c.0; timeTexts = c.1; authors = c.2; bankTids = c.3; gameTids = c.4
        WoolStorage.save(kept, "items.json")
        DetailCache.clearOlderThan(days: days, fav: favTids)
        scheduleDedup()
    }
    func toggleFav(_ tid: String) {
        if favTids.contains(tid) { favTids.remove(tid) } else { favTids.insert(tid) }
        WoolStorage.saveMarks(read: readTids, fav: favTids)
    }

    private func precompute(_ list: [WoolItem]) -> ([String: WoolHighlight], [String: String], [String: String], Set<String>, Set<String>) {
        var hl: [String: WoolHighlight] = [:]; var tt: [String: String] = [:]; var au: [String: String] = [:]
        // 分类板块一次算好存集合，筛选时直接查，不逐行跑关键词（防卡）
        var bank: Set<String> = []; var game: Set<String> = []
        for it in list {
            if HighlightExtractor.isBank(title: it.title) { bank.insert(it.tid) }
            if HighlightExtractor.isGame(title: it.title) { game.insert(it.tid) }
        }
        // 只预计算前200行，其余行滚动到时现算（Highlight有小缓存），600条不全量常驻三份字典
        for it in list.prefix(200) {
            hl[it.tid] = HighlightExtractor.extract(title: it.title)
            tt[it.tid] = WoolDate.text(it.date)
            if let a = UserDefaults.standard.string(forKey: "author_\(it.tid)") { au[it.tid] = a }
        }
        return (hl, tt, au, bank, game)
    }

    private let listURL = URL(string: "https://app.kiko.loc.cc:8443/api/kanong/pushed")!
    private let seenKey = "seenTids"
    private let cacheKey = "cachedItems"

    init() {
        let marks = WoolStorage.loadMarks()
        readTids = Set(marks.read); favTids = Set(marks.fav)
        var cached = WoolStorage.load([WoolItem].self, "items.json") ?? []
        if cached.isEmpty, let data = UserDefaults.standard.data(forKey: cacheKey),
           let old = try? JSONDecoder().decode([WoolItem].self, from: data) {
            cached = old
            WoolStorage.save(cached, "items.json")
        }
        if !cached.isEmpty {
            items = cached
            let c = precompute(cached)
            highlights = c.0; timeTexts = c.1; authors = c.2; bankTids = c.3; gameTids = c.4
        }
    }

    private var lastRefreshAt: Date?
    private var toastTask: Task<Void, Never>?
    /// 切后台主动释放：详情内存缓存/重点缓存/网络缓存/预取/提示定时全停，列表数据留着（小）
    func releaseMemory() {
        DetailCache.releaseMemory()
        HighlightExtractor.clearCache()
        WoolNet.releaseMemory()
        highlights = [:]; timeTexts = [:]; authors = [:]
        toastTask?.cancel(); toastTask = nil
        toastText = nil
    }
    /// 回前台恢复切后台释放的预计算字典
    func restorePrecompute() {
        guard highlights.isEmpty, !items.isEmpty else { return }
        let c = precompute(items)
        highlights = c.0; timeTexts = c.1; authors = c.2; bankTids = c.3; gameTids = c.4
    }
    func refresh(notifyEnabled: Bool, force: Bool = false, minInterval: TimeInterval = 60) async {
        if loading { return }
        if !force, let last = lastRefreshAt, Date().timeIntervalSince(last) < minInterval, !items.isEmpty { return }
        loading = true
        defer { loading = false }
        do {
            var req = URLRequest(url: listURL)
            req.timeoutInterval = 20
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, resp) = try await WoolNet.session.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode(PushedResponse.self, from: data)
            // 去重：重复 tid 会让 List 差分错乱、行重影
            var seenTid = Set<String>()
            let fetched = decoded.items.filter { seenTid.insert($0.tid).inserted }
            // 与本地历史合并：服务器只给最近的，旧的本地留着，断网也能看
            let fetchedTids = Set(fetched.map(\.tid))
            let history = items.filter { !fetchedTids.contains($0.tid) }
            let list = Array((fetched + history).prefix(WoolStorage.maxItems))
            let seen = Set(UserDefaults.standard.stringArray(forKey: seenKey) ?? [])
            let fresh = list.filter { !seen.contains($0.tid) }
            let oldTids = Set(items.map(\.tid))
            let added = list.filter { !oldTids.contains($0.tid) }.count
            if !seen.isEmpty && notifyEnabled && !fresh.isEmpty {
                Self.notify(fresh)
            }
            lastRefreshAt = Date()
            // 手动下拉刷新：已缓存详情标记过期，下次点进拉最新评论（不逐个拉，省流量）
            if force { DetailCache.markAllStale() }
            let changed = list.map(\.tid) != items.map(\.tid)
            let c = changed ? precompute(list) : nil
            // 所有状态一次无动画提交，避免多次重绘导致列表重影/跳动
            var tx = Transaction(); tx.disablesAnimations = true
            withTransaction(tx) {
                if !seen.isEmpty { newTids.formUnion(fresh.map(\.tid)) }
                if let c {
                    items = list
                    highlights = c.0; timeTexts = c.1; authors = c.2; bankTids = c.3; gameTids = c.4
                }
                errorText = nil
                lastUpdated = Date()
                if force {
                    toastText = added > 0 ? "已刷新 · 新增 \(added) 条" : "已是最新"
                }
            }
            if force { scheduleToastClear() }
            // 预取默认关（省内存防后台被杀），点开详情再拉
            UserDefaults.standard.set(Array(list.map(\.tid).prefix(1200)), forKey: seenKey)
            WoolStorage.save(list, "items.json")
            if changed { scheduleDedup() }
        } catch {
            var tx = Transaction(); tx.disablesAnimations = true
            withTransaction(tx) {
                errorText = "拉不到羊毛列表，检查网络后下拉重试"
                if force { toastText = "刷新失败，检查网络" }
            }
            if force { scheduleToastClear() }
        }
    }

    private func scheduleToastClear() {
        toastToken += 1
        let token = toastToken
        toastTask?.cancel()
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if toastToken == token { toastText = nil }
        }
    }

    private static func notify(_ fresh: [WoolItem]) {
        let center = UNUserNotificationCenter.current()
        for item in fresh.prefix(3) {
            let content = UNMutableNotificationContent()
            content.title = "新羊毛"
            content.body = item.title
            content.sound = .default
            let req = UNNotificationRequest(
                identifier: "wool-\(item.tid)", content: content, trigger: nil)
            center.add(req)
        }
        if fresh.count > 3 {
            let content = UNMutableNotificationContent()
            content.title = "新羊毛"
            content.body = "还有 \(fresh.count - 3) 条新羊毛，打开 App 看"
            content.sound = .default
            center.add(UNNotificationRequest(
                identifier: "wool-more-\(Int(Date().timeIntervalSince1970))",
                content: content, trigger: nil))
        }
    }

    // MARK: - 羊毛助手数据源

    /// 打开 App / 回前台时调：先后台读本地缓存，再看距上次拉取是否超过 6 小时，
    /// 超过才后台下载解析（9.5MB，不卡界面）；拉取失败保留上次缓存。
    /// 数据源开关关着时只读缓存不拉取（关只隐藏不删本地）。
    func startAssistant(notifyEnabled: Bool, sourceEnabled: Bool) async {
        if assistantBusy { return }
        assistantBusy = true
        defer { assistantBusy = false }
        if !assistantLoaded {
            let cache = await Task.detached(priority: .utility) {
                AssistantFeed.loadCache()
            }.value
            assistantLoaded = true
            if let cache {
                assistantItems = cache.items
                assistantGeneratedAt = cache.generatedAt
                assistantMaxId = cache.maxId
                assistantSeenIds = Set(cache.seenIds)
                if cache.fetchedAt > 0 {
                    assistantFetchedAt = Date(timeIntervalSince1970: cache.fetchedAt)
                }
                scheduleDedup()
            }
        }
        guard sourceEnabled else { return }
        let last = assistantFetchedAt
            ?? (UserDefaults.standard.object(forKey: "assistantFetchedAt") as? Double)
                .map { Date(timeIntervalSince1970: $0) }
        if let last, !assistantItems.isEmpty,
           Date().timeIntervalSince(last) < 6 * 3600 { return }
        guard let fetched = await AssistantFeed.fetch() else { return }
        let now = Date()
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: "assistantFetchedAt")
        assistantFetchedAt = now
        // generatedAt + 最大 id 没变：不重复处理（不换列表、不去重、不通知），只更新拉取时间
        if !assistantItems.isEmpty,
           fetched.generatedAt == assistantGeneratedAt,
           fetched.maxId == assistantMaxId {
            persistAssistantCache()
            return
        }
        // 首次拉取建基线不通知；之后只对新增 id 且通过默认过滤
        // （非信用卡、全国/广西、未过期）的发一条汇总通知，同一活动不重复通知
        let isBaseline = assistantSeenIds.isEmpty
        let today = AssistantDate.todayDays()
        let eligible = fetched.items.filter {
            !assistantSeenIds.contains($0.id)
                && !$0.isCredit && $0.regionKind != 2 && $0.validToDays >= today
        }
        if !isBaseline, notifyEnabled, !eligible.isEmpty {
            AssistantFeed.notify(eligible)
            newAssistantIds.formUnion(eligible.map(\.id))
        }
        assistantSeenIds.formUnion(fetched.items.map(\.id))
        if assistantSeenIds.count > 10000 {
            assistantSeenIds = Set(fetched.items.map(\.id))
        }
        assistantItems = fetched.items
        assistantGeneratedAt = fetched.generatedAt
        assistantMaxId = fetched.maxId
        persistAssistantCache()
        scheduleDedup()
    }

    private func persistAssistantCache() {
        let cache = AssistantCache(
            generatedAt: assistantGeneratedAt,
            maxId: assistantMaxId,
            fetchedAt: assistantFetchedAt?.timeIntervalSince1970 ?? 0,
            seenIds: Array(assistantSeenIds),
            items: assistantItems)
        Task.detached(priority: .utility) { AssistantFeed.saveCache(cache) }
    }

    /// 跨源去重后台预计算，结果存集合，列表行只查集合不重算
    func scheduleDedup() {
        dedupToken += 1
        let token = dedupToken
        let kanong = items
        let assistant = assistantItems
        guard !kanong.isEmpty, !assistant.isEmpty else {
            hiddenAssistantIds = []; mergedKanongTids = []; mergedOfficialTids = []
            return
        }
        Task {
            let result = await Task.detached(priority: .utility) {
                AssistantFeed.dedup(kanong: kanong, assistant: assistant)
            }.value
            guard token == dedupToken else { return }
            hiddenAssistantIds = result.hiddenAssistantIds
            mergedKanongTids = result.mergedKanongTids
            mergedOfficialTids = result.mergedOfficialTids
        }
    }
}


/// 卡农 Cookie：用户自己在设置里粘贴，只存本机钥匙串，界面不回显全文。
enum KanongCookie {
    private static let service = "com.kiko.wool"
    private static let account = "kanong-cookie"
    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }
    /// 三种粘法都认：整段 cURL、Cookie:/Cookie; 开头整行、纯 Cookie 值
    static func normalize(_ raw: String) -> String {
        let text = raw
            .replacingOccurrences(of: "\\\r\n", with: " ")
            .replacingOccurrences(of: "\\\n", with: " ")
        func firstGroup(_ pattern: String, in s: String, group: Int) -> String? {
            guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
            let ns = s as NSString
            guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)),
                  m.numberOfRanges > group,
                  m.range(at: group).location != NSNotFound else { return nil }
            return ns.substring(with: m.range(at: group))
        }
        var value: String?
        // a) cURL：-H 'Cookie: ...' / --header "Cookie; ..." / --cookie '...' / -b '...'
        let curlPatterns: [(String, Int)] = [
            (#"(?is)(?<![\w-])(?:-H|--header)\s+(['"])\s*cookie\s*[:;]\s*(.*?)\1"#, 2),
            (#"(?is)(?<![\w-])(?:--cookie|-b)\s+(['"])(.*?)\1"#, 2),
            (#"(?is)(?<![\w-])(?:--cookie|-b)\s+([^\s'"\\]+)"#, 1)
        ]
        for (pattern, group) in curlPatterns {
            if let v = firstGroup(pattern, in: text, group: group), !v.isEmpty {
                value = v
                break
            }
        }
        // b) Cookie: 或 Cookie; 开头（Stream 显示是分号）；整段请求头时截到下一个请求头之前
        if value == nil, let rest = firstGroup(#"(?is)(?:^|\n)\s*cookie\s*[:;]\s*(.*)"#, in: text, group: 1) {
            var v = rest
            if let re = try? NSRegularExpression(
                pattern: #"(?im)\n\s*(?:connection|host|accept|content-type|content-length|origin|referer|user-agent|x-requested-with|sec-fetch-[a-z-]+|accept-language|accept-encoding|priority)\s*[:;]"#) {
                let ns = v as NSString
                if let m = re.firstMatch(in: v, range: NSRange(location: 0, length: ns.length)) {
                    v = ns.substring(to: m.range.location)
                }
            }
            value = v
        }
        // c) 纯 Cookie 值
        var t = (value ?? text)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        if let re = try? NSRegularExpression(pattern: #"\s+"#) {
            t = re.stringByReplacingMatches(
                in: t, range: NSRange(location: 0, length: (t as NSString).length), withTemplate: " ")
        }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count >= 2, (t.hasPrefix("'") && t.hasSuffix("'")) || (t.hasPrefix("\"") && t.hasSuffix("\"")) {
            t = String(t.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
        }
        return t
    }
    static func load() -> String? {
        var q = baseQuery
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data,
              let text = String(data: data, encoding: .utf8),
              !text.isEmpty else { return nil }
        return text
    }
    static var isSaved: Bool { load() != nil }
    @discardableResult
    static func save(_ raw: String) -> Bool {
        let text = normalize(raw)
        guard text.contains("=") else { return false }
        SecItemDelete(baseQuery as CFDictionary)
        var q = baseQuery
        q[kSecValueData as String] = Data(text.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
    static func clear() { SecItemDelete(baseQuery as CFDictionary) }
}

/// 用卡农 Cookie 发评论（接口为用户在卡农 App 评论时实抓确认）。
enum KanongComment {
    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpCookieStorage = nil
        cfg.httpShouldSetCookies = false
        return URLSession(configuration: cfg)
    }()
    private static func formEncode(_ v: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
    }
    /// 成功返回 nil，失败返回人话原因（优先服务器 msg）
    static func post(tid: String, content: String, cookie: String) async -> String? {
        guard let url = URL(string: "https://dai.kanongwang.com/mag/circle/v1/Forum/replyAdd")
        else { return "评论失败，稍后再试" }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 20
        req.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        req.setValue(cookie, forHTTPHeaderField: "Cookie")
        req.setValue("https://dai.kanongwang.com", forHTTPHeaderField: "Origin")
        req.setValue("https://dai.kanongwang.com/mag/circle/v1/forum/threadViewPage?tid=\(tid)&circle_id=&themecolor=31BC9D",
                     forHTTPHeaderField: "Referer")
        req.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")
        // 与卡农 App 相近的通用 UA，不带设备唯一标识
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 MAGAPPX|6.6.1",
                     forHTTPHeaderField: "User-Agent")
        // circle_id=129 为 fid=169 帖子实抓值，是否固定未验证
        let fields: [(String, String)] = [
            ("source", "qiniu"), ("from_push", ""), ("tid", tid),
            ("circle_id", "129"), ("content", content),
            ("auth", ""), ("video", ""), ("vest_id", "")
        ]
        req.httpBody = fields
            .map { "\(formEncode($0.0))=\(formEncode($0.1))" }
            .joined(separator: "&").data(using: .utf8)
        do {
            let (data, resp) = try await session.data(for: req)
            let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            if (obj?["success"] as? Bool) == true { return nil }
            if let msg = obj?["msg"] as? String,
               !msg.trimmingCharacters(in: .whitespaces).isEmpty {
                return msg
            }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            return code == 200 ? "评论失败，Cookie 可能过期了，重新抓一份填进来"
                               : "评论失败（\(code)），稍后再试"
        } catch {
            return "评论失败，检查网络后重试"
        }
    }
}

/// 回复/消息通知：用户在设置里粘贴 Stream 实抓的 unReadMsg 整条地址（含自己的 token），
/// 只存本机钥匙串，界面不回显；前台定时查 unRead，变多才发本地通知。
enum KanongReplyNotice {
    private static let service = "com.kiko.wool"
    private static let account = "kanong-unread-url"
    private static let baselineKey = "kanongUnreadBaseline"
    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }
    /// 从粘贴内容里提取 unReadMsg 地址并校验（须含 token=，域名须为实抓域名）
    static func extractURL(_ raw: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: #"https?://[^\s'"<>]*unReadMsg[^\s'"<>]*"#) else { return nil }
        let ns = raw as NSString
        guard let m = re.firstMatch(in: raw, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var text = ns.substring(with: m.range)
        while let last = text.last, ".,;)]}".contains(last) { text.removeLast() }
        guard text.contains("token="),
              let url = URL(string: text),
              url.host == "daikn.chat.magcloud.net" else { return nil }
        return text
    }
    static func load() -> String? {
        var q = baseQuery
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data,
              let text = String(data: data, encoding: .utf8),
              !text.isEmpty else { return nil }
        return text
    }
    static var isSaved: Bool { load() != nil }
    @discardableResult
    static func save(_ raw: String) -> Bool {
        guard let text = extractURL(raw) else { return false }
        SecItemDelete(baseQuery as CFDictionary)
        var q = baseQuery
        q[kSecValueData as String] = Data(text.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(q as CFDictionary, nil) == errSecSuccess else { return false }
        // 换了地址重新记基线，首次查只记数不通知
        UserDefaults.standard.removeObject(forKey: baselineKey)
        return true
    }
    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
        UserDefaults.standard.removeObject(forKey: baselineKey)
    }
    /// msgs 内部字段未经实抓验证：容错取常见字段名，取不到返回 nil 只报条数
    private static func summary(from msgs: [Any]) -> String? {
        guard let first = msgs.first as? [String: Any] else { return nil }
        func pick(_ keys: [String]) -> String? {
            for k in keys {
                if let v = first[k] as? String {
                    let t = v.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { return String(t.prefix(80)) }
                }
            }
            return nil
        }
        let who = pick(["sender", "from", "nickname", "name", "author", "username", "user_name"])
        let what = pick(["content", "text", "msg", "message", "body", "title"])
        switch (who, what) {
        case let (w?, t?): return "\(w)：\(t)"
        case let (nil, t?): return t
        case let (w?, nil): return w
        default: return nil
        }
    }
    /// 查一次未读数。失败静默下次再查；不打日志（地址里有 token）。
    static func check() async {
        guard let text = load(), let url = URL(string: text) else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let unRead = (obj["unRead"] as? NSNumber)?.intValue else { return }
        let defaults = UserDefaults.standard
        let baseline = defaults.object(forKey: baselineKey) as? Int
        defaults.set(unRead, forKey: baselineKey)
        guard let baseline, unRead > baseline else { return }
        let content = UNMutableNotificationContent()
        content.title = "卡农有新回复/消息"
        var body = "未读 \(unRead) 条"
        if let msgs = obj["msgs"] as? [Any], let s = summary(from: msgs) {
            body += " · \(s)"
        }
        content.body = body
        content.sound = .default
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "wool-reply-\(Int(Date().timeIntervalSince1970))",
            content: content, trigger: nil))
    }
}

enum WoolFilter: String, CaseIterable {
    case all = "全部"
    case bank = "银行"
    case game = "游戏"
    case link = "有链接"
    case qr = "有二维码"
    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .bank: return "building.2.fill"
        case .game: return "gamecontroller.fill"
        case .link: return "link"
        case .qr: return "qrcode"
        }
    }
    /// 筛选条只放分类板块；有链接/有二维码在今日卡片里点
    var inBar: Bool { self == .all || self == .bank || self == .game }
}

/// 全 App 统一视觉：橙→粉渐变（与 App 图标一致）
enum WoolTheme {
    static let orange = Color(red: 1.0, green: 0.54, blue: 0.0)
    static let pink = Color(red: 1.0, green: 0.18, blue: 0.47)
    /// 金额粉 #FF5C9E（浅粉预览最后一个，用户选定）
    static let amount = Color(red: 1.0, green: 0.361, blue: 0.620)
    static var gradient: LinearGradient {
        LinearGradient(colors: [orange, pink],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// 按压缩小反馈
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

struct ContentView: View {
    @StateObject private var store = WoolStore()
    @AppStorage("notifyEnabled") private var notifyEnabled = true
    @AppStorage("kanongSourceEnabled") private var kanongSourceEnabled = true
    @AppStorage("assistantSourceEnabled") private var assistantSourceEnabled = true
    @AppStorage("showCreditActivities") private var showCreditActivities = false
    @State private var filter: WoolFilter = .all
    @State private var sourceFilter: SourceFilter = .all
    @State private var flyOnly = false
    @State private var search = ""
    @State private var showSettings = false
    @State private var selected: FeedEntry?
    @State private var visibleCount = 100
    @State private var confirmClear = false
    @State private var cookieInput = ""
    @State private var cookieSaved = false
    @State private var confirmClearCookie = false
    @State private var cookieMsg: String?
    @State private var replyInput = ""
    @State private var replySaved = false
    @State private var confirmClearReply = false
    @State private var replyMsg: String?
    @Environment(\.scenePhase) private var scenePhase

    /// 基础条目：数据源开关 + 跨源去重隐藏 + 羊毛默认过滤
    /// （信用卡默认隐藏、地方默认隐藏点「可飞」才显示、过期隐藏）。
    /// 只查预计算字段/集合，不解析日期不跑正则，滚动不卡。
    private func baseEntries(today: Int) -> [FeedEntry] {
        var out: [FeedEntry] = []
        out.reserveCapacity(store.items.count + store.assistantItems.count)
        if kanongSourceEnabled {
            for item in store.items { out.append(.kanong(item)) }
        }
        if assistantSourceEnabled {
            for a in store.assistantItems {
                if kanongSourceEnabled, store.hiddenAssistantIds.contains(a.id) { continue }
                if a.isCredit, !showCreditActivities { continue }
                if a.regionKind == 2, !flyOnly { continue }
                if a.validToDays < today { continue }
                out.append(.assistant(a))
            }
        }
        return out
    }

    /// 分类/来源/搜索叠加筛选，两源混合按时间倒序
    private func shownEntries(_ base: [FeedEntry]) -> [FeedEntry] {
        let list = base.filter { entry in
            switch filter {
            case .all: break
            case .bank:
                // 羊毛助手条目只进银行分类，不进游戏
                if case .kanong(let item) = entry,
                   !store.bankTids.contains(item.tid) { return false }
            case .game:
                switch entry {
                case .kanong(let item):
                    if !store.gameTids.contains(item.tid) { return false }
                case .assistant: return false
                }
            case .link: if !entry.hasLink { return false }
            case .qr: if !entry.hasQr { return false }
            }
            switch sourceFilter {
            case .all: break
            case .kanong:
                if case .assistant = entry { return false }
            case .assistant:
                // 合并过的卡农帖也算羊毛助手来源
                if case .kanong(let item) = entry,
                   !store.mergedKanongTids.contains(item.tid) { return false }
            case .official:
                switch entry {
                case .assistant(let a):
                    if !a.hasOfficial { return false }
                case .kanong(let item):
                    if !store.mergedOfficialTids.contains(item.tid) { return false }
                }
            }
            if !search.isEmpty {
                switch entry {
                case .kanong(let item):
                    if !item.title.localizedCaseInsensitiveContains(search) { return false }
                case .assistant(let a):
                    if !a.title.localizedCaseInsensitiveContains(search),
                       !a.institution.localizedCaseInsensitiveContains(search) { return false }
                }
            }
            return true
        }
        return list.sorted { $0.timeKey > $1.timeKey }
    }

    var body: some View {
        let today = AssistantDate.todayDays()
        let base = baseEntries(today: today)
        let shown = shownEntries(base)
        var linkTotal = 0
        var qrTotal = 0
        for entry in base {
            if entry.hasLink { linkTotal += 1 }
            if entry.hasQr { qrTotal += 1 }
        }
        return NavigationStack {
            VStack(spacing: 0) {

                if let errorText = store.errorText, base.isEmpty {
                    headerCard(total: base.count, linkCount: linkTotal, qrCount: qrTotal)
                    filterSection
                    Spacer()
                    Text(errorText).foregroundColor(.secondary)
                    Button {
                        Task { await store.refresh(notifyEnabled: notifyEnabled, force: true) }
                    } label: {
                        Label("重试", systemImage: "arrow.clockwise")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(WoolTheme.gradient))
                            .shadow(color: WoolTheme.pink.opacity(0.35), radius: 8, y: 3)
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.top, 10)
                    Spacer()
                } else if shown.isEmpty && !store.loading {
                    headerCard(total: base.count, linkCount: linkTotal, qrCount: qrTotal)
                    filterSection
                    Spacer()
                    Text(base.isEmpty
                         ? (kanongSourceEnabled || assistantSourceEnabled
                            ? "正在拉羊毛…" : "两个数据源都关了，去设置里打开")
                         : "没有符合的羊毛")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List {
                        headerCard(total: base.count, linkCount: linkTotal, qrCount: qrTotal)
                            .id("wool-header")
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowBackground(Color.clear)
                        filterSection
                            .id("wool-filter")
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowBackground(Color.clear)
                        ForEach(Array(shown.prefix(visibleCount))) { entry in
                            // 稳妥导航：整行按钮只设选中项，不在点击瞬间改任何列表状态
                            // （旧版 simultaneousGesture 改已读触发列表重绘，会打断 push 转场、点不进去）
                            Button {
                                selected = entry
                            } label: {
                                entryRow(entry, today: today)
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                            .listRowBackground(Color.clear)
                        }
                        if shown.count > visibleCount {
                            Button {
                                visibleCount += 100
                            } label: {
                                Text("加载更多（还有 \(shown.count - visibleCount) 条）")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(WoolTheme.gradient))
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            .listRowBackground(Color.clear)
                        }
                        Color.clear.frame(height: 28)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color(.systemGroupedBackground))
                    .refreshable {
                        // 羊毛助手仍守 6 小时规则（9.5MB 不跟下拉硬拉），后台查不挡刷新动画
                        Task {
                            await store.startAssistant(notifyEnabled: notifyEnabled,
                                                       sourceEnabled: assistantSourceEnabled)
                        }
                        await store.refresh(notifyEnabled: notifyEnabled, force: true)
                    }
                }
            }
            .navigationTitle("羊毛监控")
            .navigationBarTitleDisplayMode(.inline)
            // iOS16 可用导航（item: 版是 iOS17 API，编译不过）
            .navigationDestination(isPresented: Binding(
                get: { selected != nil },
                set: { if !$0 { selected = nil } })) {
                if let entry = selected {
                    switch entry {
                    case .kanong(let item):
                        DetailView(item: item,
                                   isFav: store.favTids.contains(item.tid),
                                   onToggleFav: { store.toggleFav(item.tid) },
                                   onRead: { store.markRead(item.tid) },
                                   sourceText: store.mergedKanongTids.contains(item.tid)
                                       && assistantSourceEnabled
                                       ? "来源：卡农·羊毛助手" : "来源：卡农",
                                   hasOfficialEntry: store.mergedOfficialTids.contains(item.tid))
                    case .assistant(let a):
                        AssistantDetailView(item: a,
                                            isFav: store.favTids.contains("a-\(a.id)"),
                                            onToggleFav: { store.toggleFav("a-\(a.id)") },
                                            onRead: { store.markRead("a-\(a.id)") })
                    }
                }
            }
            .onChange(of: filter) { _ in visibleCount = 100 }
            .onChange(of: sourceFilter) { _ in visibleCount = 100 }
            .onChange(of: flyOnly) { _ in visibleCount = 100 }
            .onChange(of: search) { _ in visibleCount = 100 }
            .onChange(of: kanongSourceEnabled) { _ in visibleCount = 100 }
            .onChange(of: showCreditActivities) { _ in visibleCount = 100 }
            .onChange(of: assistantSourceEnabled) { on in
                visibleCount = 100
                if on {
                    Task {
                        await store.startAssistant(notifyEnabled: notifyEnabled,
                                                   sourceEnabled: true)
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜标题，比如农行")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "gearshape.fill")
                            Text("设置").font(.subheadline.bold())
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(WoolTheme.gradient)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                            .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                            .overlay(Capsule().stroke(Color.primary.opacity(0.06), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .overlay(alignment: .top) {
                if let toast = store.toastText {
                    Text(toast)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(WoolTheme.gradient))
                        .shadow(color: WoolTheme.pink.opacity(0.35), radius: 8, y: 3)
                        .padding(.top, 6)
                        .transition(.opacity)
                }
            }
            .sheet(isPresented: $showSettings) {
                settingsSheet
            }
            .task {
                // 羊毛助手后台读缓存/按 6 小时规则拉取，与卡农刷新并行不互相挡
                Task {
                    await store.startAssistant(notifyEnabled: notifyEnabled,
                                               sourceEnabled: assistantSourceEnabled)
                }
                await store.refresh(notifyEnabled: notifyEnabled)
            }
            // 回复通知：前台每60秒查一次未读，回前台立即查；切后台随 scenePhase 变化自动停
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                while !Task.isCancelled {
                    await KanongReplyNotice.check()
                    try? await Task.sleep(nanoseconds: 60_000_000_000)
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .background {
                    // 切后台立刻释放大户内存，回来才不容易被系统终止
                    store.releaseMemory()
                } else if phase == .active {
                    store.restorePrecompute()
                    // 回前台轻量恢复：5分钟内不重拉全量，手动刷新不受影响
                    Task { await store.refresh(notifyEnabled: notifyEnabled, minInterval: 300) }
                    // 羊毛助手距上次拉取超 6 小时才拉
                    Task {
                        await store.startAssistant(notifyEnabled: notifyEnabled,
                                                   sourceEnabled: assistantSourceEnabled)
                    }
                }
            }
        }
    }

    private func headerCard(total: Int, linkCount: Int, qrCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 10) {
                Text("羊")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(WoolTheme.gradient)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                VStack(alignment: .leading, spacing: 2) {
                    Text("今日羊毛 \(total) 条")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(headerSubtitle)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer()
                ProgressView().tint(.white).controlSize(.small).frame(width: 18, height: 18).opacity(store.loading ? 1 : 0)
            }
            // 有链接/有二维码放卡片里，点一下筛选，再点一下取消
            HStack(spacing: 10) {
                headerChip(filter: .link, text: "有链接 \(linkCount)")
                headerChip(filter: .qr, text: "有二维码 \(qrCount)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(WoolTheme.gradient))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func headerChip(filter f: WoolFilter, text: String) -> some View {
        let selected = filter == f
        return Button {
            filter = selected ? .all : f
        } label: {
            HStack(spacing: 6) {
                Image(systemName: f.icon).font(.system(size: 14, weight: .bold))
                Text(text).font(.subheadline.bold())
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy))
                }
            }
            .foregroundColor(selected ? WoolTheme.pink : .white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Capsule().fill(selected ? Color.white : Color.white.opacity(0.22)))
            .overlay(Capsule().stroke(Color.white.opacity(selected ? 0 : 0.35), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }

    private var filterBar: some View {
        HStack(spacing: 4) {
            ForEach(WoolFilter.allCases.filter(\.inBar), id: \.self) { f in
                let selected = filter == f
                Button {
                    filter = f
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: f.icon)
                            .font(.system(size: 13, weight: .bold))
                        Text(f.rawValue)
                            .font(.subheadline.bold())
                    }
                    .foregroundColor(selected ? .white : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if selected {
                            Capsule().fill(WoolTheme.gradient)
                                .shadow(color: WoolTheme.pink.opacity(0.35), radius: 8, y: 3)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
        .overlay(Capsule().stroke(Color.primary.opacity(0.05), lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var headerSubtitle: String {
        if store.items.isEmpty, store.assistantItems.isEmpty { return "正在拉取…" }
        var parts: [String] = []
        if let first = store.items.first {
            parts.append("卡农最新 \(WoolDate.text(first.date))")
        }
        if !store.assistantGeneratedAt.isEmpty {
            parts.append("羊毛助手数据 \(store.assistantGeneratedAt) 更新")
        }
        return parts.joined(separator: " · ")
    }

    /// 分类条 + 来源筛选行（全部来源/卡农/羊毛助手/官方 + 可飞）
    private var filterSection: some View {
        VStack(spacing: 0) {
            filterBar
            sourceBar
        }
    }

    private var sourceBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SourceFilter.allCases, id: \.self) { s in
                    sourceChip(text: s.rawValue, icon: s.icon,
                               selected: sourceFilter == s) {
                        sourceFilter = s
                    }
                }
                // 可飞：地方活动默认隐藏，点开才显示，再点取消
                sourceChip(text: "可飞", icon: "paperplane.fill",
                           selected: flyOnly) {
                    flyOnly.toggle()
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 10)
    }

    private func sourceChip(text: String, icon: String, selected: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 12, weight: .bold))
                Text(text).font(.subheadline.bold())
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy))
                }
            }
            .foregroundColor(selected ? .white : .secondary)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background(Capsule().fill(selected
                ? AnyShapeStyle(WoolTheme.gradient)
                : AnyShapeStyle(Color(.secondarySystemGroupedBackground))))
            .overlay(Capsule().stroke(Color.primary.opacity(0.05), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }

    private func entryRow(_ entry: FeedEntry, today: Int) -> some View {
        switch entry {
        case .kanong(let item): return AnyView(row(item))
        case .assistant(let a): return AnyView(assistantRow(a, today: today))
        }
    }

    private func row(_ item: WoolItem) -> some View {
        let hl = store.highlights[item.tid] ?? HighlightExtractor.extract(title: item.title)
        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                if hl.hasAny || store.newTids.contains(item.tid) {
                    HStack(spacing: 7) {
                        if store.newTids.contains(item.tid) {
                            Text("新")
                                .font(.caption2.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(WoolTheme.gradient))
                        }
                        if let amount = hl.amount {
                            Text(amount)
                                .font(.system(size: 20, weight: .heavy, design: .rounded))
                                .foregroundColor(WoolTheme.amount)
                        }
                        if let platform = hl.platform { tag(platform, icon: "building.2", WoolTheme.orange, big: true) }
                        if let type = hl.type { tag(type, icon: "ticket", WoolTheme.pink) }
                    }
                }
                Text(hl.cleanTitle.isEmpty ? "（无标题）" : hl.cleanTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(store.readTids.contains(item.tid) ? .secondary : .primary)
                    .lineSpacing(2)
                    .lineLimit(2)
                HStack(spacing: 7) {
                    if let author = store.authors[item.tid] {
                        HStack(spacing: 3) {
                            Image(systemName: "person").font(.system(size: 11))
                            Text(author).lineLimit(1)
                        }
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "clock").font(.system(size: 11))
                        Text(store.timeTexts[item.tid] ?? WoolDate.text(item.date))
                    }
                    if store.favTids.contains(item.tid) { tag("已收藏", icon: "star.fill", WoolTheme.orange) }
                    if store.readTids.contains(item.tid) { tag("已看", icon: "eye", .secondary) }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                HStack(spacing: 7) {
                    if store.mergedKanongTids.contains(item.tid), assistantSourceEnabled {
                        tag("来源：卡农·羊毛助手", icon: "newspaper.fill", WoolTheme.orange)
                    } else {
                        tag("来源：卡农", icon: "newspaper.fill", WoolTheme.orange)
                    }
                    if store.mergedOfficialTids.contains(item.tid) {
                        tag("含官方入口", icon: "checkmark.seal.fill", WoolTheme.pink)
                    }
                    if item.hasLink { tag("有链接", icon: "link", WoolTheme.orange) }
                    if item.hasQr { tag("有二维码", icon: "qrcode", WoolTheme.pink) }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary.opacity(0.6))
        }
        .padding(15)
        .contentShape(Rectangle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground)))
    }

    private func assistantRow(_ a: AssistantItem, today: Int) -> some View {
        let isRead = store.readTids.contains("a-\(a.id)")
        let deadline = AssistantDate.deadlineText(validTo: a.validTo,
                                                  validToDays: a.validToDays,
                                                  today: today)
        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    if store.newAssistantIds.contains(a.id) {
                        Text("新")
                            .font(.caption2.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(WoolTheme.gradient))
                    }
                    if !a.discount.isEmpty {
                        Text(a.discount)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(WoolTheme.amount)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    if !a.institution.isEmpty {
                        tag(a.institution, icon: "building.2", WoolTheme.orange, big: true)
                            .lineLimit(1)
                    }
                }
                Text(a.title.isEmpty ? "（无标题）" : a.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(isRead ? .secondary : .primary)
                    .lineSpacing(2)
                    .lineLimit(2)
                HStack(spacing: 7) {
                    if !a.region.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "mappin").font(.system(size: 11))
                            Text(a.region).lineLimit(1)
                        }
                    }
                    if !deadline.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "clock").font(.system(size: 11))
                            Text(deadline).lineLimit(1)
                        }
                    }
                    if store.favTids.contains("a-\(a.id)") {
                        tag("已收藏", icon: "star.fill", WoolTheme.orange)
                    }
                    if isRead { tag("已看", icon: "eye", .secondary) }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                HStack(spacing: 7) {
                    tag("来源：羊毛助手", icon: "pawprint.fill", WoolTheme.pink)
                    if a.hasOfficial {
                        tag("含官方入口", icon: "checkmark.seal.fill", WoolTheme.orange)
                    }
                    if a.isCredit { tag("信用卡", icon: "creditcard", .secondary) }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary.opacity(0.6))
        }
        .padding(15)
        .contentShape(Rectangle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground)))
    }

    private func tag(_ text: String, icon: String, _ color: Color, big: Bool = false) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: big ? 12 : 10, weight: .bold))
            Text(text)
        }
        .font(big ? .system(size: 13, weight: .bold) : .caption2.bold())
        .foregroundColor(color)
        .padding(.horizontal, big ? 9 : 7)
        .padding(.vertical, big ? 4 : 3)
        .background(Capsule().fill(color.opacity(0.12)))
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("通知") {
                    Toggle("新羊毛本地通知", isOn: $notifyEnabled)
                        .onChange(of: notifyEnabled) { on in
                            if on { requestNotifyPermission() }
                        }
                    Text("打开 App 或下拉刷新发现新羊毛时会发本地通知。iOS 侧载 App 后台会被系统限制，不能保证关着 App 也实时推送；微信推送照常不受影响。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("数据源") {
                    Toggle("卡农帖子", isOn: $kanongSourceEnabled)
                    Toggle("羊毛助手活动", isOn: $assistantSourceEnabled)
                    Toggle("显示信用卡活动", isOn: $showCreditActivities)
                    Text("关掉某个数据源只是不显示，本地数据不删。信用卡活动默认不显示，打开后羊毛助手的信用卡活动也进列表。地方活动默认不显示，点列表顶部「可飞」才显示。羊毛助手数据打开 App 时距上次拉取超过 6 小时才更新。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    if !store.assistantGeneratedAt.isEmpty {
                        HStack {
                            Text("羊毛助手数据更新")
                            Spacer()
                            Text(store.assistantGeneratedAt).foregroundColor(.secondary)
                        }
                    }
                }
                Section("卡农评论") {
                    HStack {
                        Text("卡农 Cookie")
                        Spacer()
                        Text(cookieSaved ? "已保存" : "未保存")
                            .foregroundColor(cookieSaved ? .green : .secondary)
                    }
                    TextField("粘贴整段 cURL 或 Cookie", text: $cookieInput, axis: .vertical)
                        .lineLimit(3...5)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    HStack {
                        Button("保存 Cookie") {
                            if KanongCookie.save(cookieInput) {
                                cookieInput = ""
                                cookieSaved = true
                                cookieMsg = "已保存，只存在这台手机里"
                            } else {
                                cookieMsg = "没认出 Cookie，复制整段 cURL 粘进来也行"
                            }
                        }
                        Spacer()
                        if cookieSaved {
                            Button("清除", role: .destructive) { confirmClearCookie = true }
                        }
                    }
                    .confirmationDialog("清除已保存的卡农 Cookie？清了就不能评论，要重新粘贴。",
                                        isPresented: $confirmClearCookie, titleVisibility: .visible) {
                        Button("清除", role: .destructive) {
                            KanongCookie.clear()
                            cookieSaved = false
                            cookieMsg = "已清除"
                        }
                        Button("取消", role: .cancel) {}
                    }
                    if let cookieMsg {
                        Text(cookieMsg).font(.footnote).foregroundColor(.secondary)
                    }
                    Text("可以复制 Stream 里那条请求的 cURL 整段粘进来，App 自动提取 Cookie；或只粘 Cookie 那一段。填好后在帖子详情页底部就能直接评论。Cookie 只存在这台手机的钥匙串里，不上传、不回显。过期了重新抓一份覆盖保存就行。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("回复通知") {
                    HStack {
                        Text("未读消息地址")
                        Spacer()
                        Text(replySaved ? "已保存" : "未保存")
                            .foregroundColor(replySaved ? .green : .secondary)
                    }
                    TextField("粘贴 unReadMsg 整条地址", text: $replyInput, axis: .vertical)
                        .lineLimit(2...4)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    HStack {
                        Button("保存地址") {
                            if KanongReplyNotice.save(replyInput) {
                                replyInput = ""
                                replySaved = true
                                replyMsg = "已保存，只存在这台手机里"
                                requestNotifyPermission()
                                Task { await KanongReplyNotice.check() }
                            } else {
                                replyMsg = "没认出地址，要粘 unReadMsg 那条整条地址"
                            }
                        }
                        Spacer()
                        if replySaved {
                            Button("清除", role: .destructive) { confirmClearReply = true }
                        }
                    }
                    .confirmationDialog("清除已保存的未读消息地址？清了就不再提醒回复，要重新粘贴。",
                                        isPresented: $confirmClearReply, titleVisibility: .visible) {
                        Button("清除", role: .destructive) {
                            KanongReplyNotice.clear()
                            replySaved = false
                            replyMsg = "已清除"
                        }
                        Button("取消", role: .cancel) {}
                    }
                    if let replyMsg {
                        Text(replyMsg).font(.footnote).foregroundColor(.secondary)
                    }
                    Text("在 Stream 里复制 unReadMsg 整条地址粘进来。有人回复或发私信时，未读数变多就发本地通知；打开 App 时立即查，之后每分钟查一次。地址只存在这台手机的钥匙串里，不上传、不回显。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("数据") {
                    HStack {
                        Text("已拉到")
                        Spacer()
                        Text("卡农 \(store.items.count) 条 · 羊毛助手 \(store.assistantItems.count) 条")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("本地保存")
                        Spacer()
                        Text("已看 \(store.readTids.count) · 收藏 \(store.favTids.count)")
                            .foregroundColor(.secondary)
                    }
                    Text("抓到的列表和看过的详情都存在手机本地，关 App 重开还在，断网能看。不会自动删，只在你点清除时删；卡农列表最多留 600 条、详情 200 条防爆存储，羊毛助手只存活动摘要。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    HStack {
                        Text("当前占用")
                        Spacer()
                        Text(String(format: "%.1f MB", Double(WoolStorage.usageBytes()) / 1048576))
                            .foregroundColor(.secondary)
                    }
                    Button(role: .destructive) { confirmClear = true } label: {
                        Label("清除保存内容", systemImage: "trash")
                    }
                    .confirmationDialog("清除多少天的保存内容？删了不能恢复，收藏的不清。",
                                        isPresented: $confirmClear, titleVisibility: .visible) {
                        Button("清7天前的", role: .destructive) { store.clearSaved(days: 7) }
                        Button("清30天前的", role: .destructive) { store.clearSaved(days: 30) }
                        Button("清全部", role: .destructive) {
                            store.clearSaved(days: nil)
                            showSettings = false
                            Task { await store.refresh(notifyEnabled: notifyEnabled, force: true) }
                            Task {
                                await store.startAssistant(notifyEnabled: notifyEnabled,
                                                           sourceEnabled: assistantSourceEnabled)
                            }
                        }
                        Button("取消", role: .cancel) {}
                    }
                    if let last = store.lastUpdated {
                        HStack {
                            Text("上次刷新")
                            Spacer()
                            Text(WoolDate.text(last)).foregroundColor(.secondary)
                        }
                    }
                }
                Section("关于") {
                    Text("羊毛监控 3.8 · 数据来自卡农已推送列表与羊毛助手")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showSettings = false }
                }
            }
            .onAppear {
                cookieSaved = KanongCookie.isSaved
                replySaved = KanongReplyNotice.isSaved
                if notifyEnabled { requestNotifyPermission() }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func requestNotifyPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
}
