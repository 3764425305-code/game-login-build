import Foundation
import UserNotifications

/// 羊毛助手活动（本地只存摘要字段，不存 offer 全文，详情跳网页看全文）。
/// regionKind/isCredit/hasOfficial/hasLink/validToDays 拉取时一次算好存下来，
/// 列表筛选只查现成字段，不逐行解析日期/跑字符串判断（流畅优先，Xs Max 也要顺）。
struct AssistantItem: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let summary: String
    let discount: String
    let institution: String
    let region: String
    let channel: String
    let cardType: String
    let validFrom: String
    let validTo: String
    let datePublished: String
    let participation: String
    let url: String
    let sources: [String]
    /// 0=全国 1=广西 2=地方
    let regionKind: Int
    let isCredit: Bool
    let hasOfficial: Bool
    let hasLink: Bool
    /// validTo 换算成天数（1970-01-01 起），无截止日期为 Int.max
    let validToDays: Int

    var officialURL: URL? {
        sources.first { $0.hasPrefix("http") }.flatMap { URL(string: $0) }
    }
    var detailURL: URL? {
        url.hasPrefix("http") ? URL(string: url) : nil
    }
}

/// 羊毛助手本地缓存：条目 + 已见 id（通知去重/首次基线）存一个文件，不进 UserDefaults。
struct AssistantCache: Codable {
    var generatedAt: String = ""
    var maxId: String = ""
    var fetchedAt: Double = 0
    var seenIds: [String] = []
    var items: [AssistantItem] = []
}

/// 日期天数换算（纯整数运算，不用 DateFormatter，筛选时零开销）
enum AssistantDate {
    static func days(_ s: String) -> Int? {
        let parts = s.prefix(10).split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        // Howard Hinnant days_from_civil
        let yy = m <= 2 ? y - 1 : y
        let era = (yy >= 0 ? yy : yy - 399) / 400
        let yoe = yy - era * 400
        let mp = m > 2 ? m - 3 : m + 9
        let doy = (153 * mp + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }
    static func todayDays() -> Int {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        guard let y = c.year, let m = c.month, let d = c.day else { return 0 }
        return days(String(format: "%04d-%02d-%02d", y, m, d)) ?? 0
    }
    /// 截止文案：还剩X天 / 今天截止 / 已过期
    static func deadlineText(validTo: String, validToDays: Int, today: Int) -> String {
        guard validToDays != Int.max, !validTo.isEmpty else { return "" }
        let left = validToDays - today
        if left < 0 { return "已过期" }
        if left == 0 { return "今天截止" }
        return "截止 \(validTo) · 还剩\(left)天"
    }
}

/// 列表统一条目：卡农帖 / 羊毛助手活动混排
enum FeedEntry: Identifiable, Hashable {
    case kanong(WoolItem)
    case assistant(AssistantItem)

    var id: String {
        switch self {
        case .kanong(let item): return "k-\(item.tid)"
        case .assistant(let item): return "a-\(item.id)"
        }
    }
    var title: String {
        switch self {
        case .kanong(let item): return item.title
        case .assistant(let item): return item.title
        }
    }
    /// 排序键：卡农 ISO 时间串、羊毛 datePublished 日期串，字典序即时间序；
    /// 同一天羊毛（纯日期）排在卡农（带时分）之后。
    var timeKey: String {
        switch self {
        case .kanong(let item): return item.time
        case .assistant(let item): return item.datePublished
        }
    }
    var hasLink: Bool {
        switch self {
        case .kanong(let item): return item.hasLink
        case .assistant(let item): return item.hasLink
        }
    }
    var hasQr: Bool {
        switch self {
        case .kanong(let item): return item.hasQr
        case .assistant: return false
        }
    }
}

/// 来源筛选（与全部/银行/游戏、有链接/有二维码叠加生效）
enum SourceFilter: String, CaseIterable {
    case all = "全部来源"
    case kanong = "卡农"
    case assistant = "羊毛助手"
    case official = "官方"
    var icon: String {
        switch self {
        case .all: return "square.stack.3d.up.fill"
        case .kanong: return "newspaper.fill"
        case .assistant: return "pawprint.fill"
        case .official: return "checkmark.seal.fill"
        }
    }
}

/// 羊毛助手数据源：拉取/解析/缓存/跨源去重/新活动通知。
/// 全部在后台执行（调用方不在主线程等解析），失败返回 nil 保留上次缓存。
enum AssistantFeed {
    private static let feedURL = URL(string: "https://bank.vooqqqm.com/activities/feed.json")!
    static let cacheFile = "assistant.json"

    // MARK: - 拉取解析

    /// 只声明要用的字段：offer/searchKeywords 等大字段解码时直接跳过，不占内存。
    private struct RawFeed: Decodable {
        let generatedAt: String
        let activities: [RawItem]
        enum CodingKeys: String, CodingKey { case generatedAt, activities }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            if let s = try? c.decode(String.self, forKey: .generatedAt) {
                generatedAt = s
            } else if let n = try? c.decode(Double.self, forKey: .generatedAt) {
                generatedAt = String(Int(n))
            } else {
                generatedAt = ""
            }
            activities = (try? c.decode([RawItem].self, forKey: .activities)) ?? []
        }
    }

    private struct RawItem: Decodable {
        let id: String
        let title: String
        let summary: String
        let discount: String
        let institution: String
        let region: String
        let channel: String
        let cardType: String
        let validFrom: String
        let validTo: String
        let datePublished: String
        let participation: String
        let url: String
        let sources: [String]
        enum CodingKeys: String, CodingKey {
            case id, title, summary, discount, institution, region, channel
            case cardType, validFrom, validTo, datePublished, participation, url, sources
        }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            func str(_ key: CodingKeys) -> String {
                ((try? c.decodeIfPresent(String.self, forKey: key)) ?? nil) ?? ""
            }
            if let s = try? c.decode(String.self, forKey: .id) {
                id = s
            } else if let n = try? c.decode(Int.self, forKey: .id) {
                id = String(n)
            } else {
                id = ""
            }
            title = str(.title)
            summary = str(.summary)
            discount = str(.discount)
            institution = str(.institution)
            region = str(.region)
            channel = str(.channel)
            cardType = str(.cardType)
            validFrom = str(.validFrom)
            validTo = str(.validTo)
            datePublished = str(.datePublished)
            participation = str(.participation)
            url = str(.url)
            sources = ((try? c.decodeIfPresent([String].self, forKey: .sources)) ?? nil) ?? []
        }
    }

    /// 拉取并解析（后台执行）。成功返回新缓存（seenIds 由调用方填），失败返回 nil。
    static func fetch() async -> AssistantCache? {
        var req = URLRequest(url: feedURL)
        req.timeoutInterval = 60
        req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, resp) = try? await WoolNet.session.data(for: req),
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              data.count > 100, data.count < 40 * 1024 * 1024,
              let raw = try? JSONDecoder().decode(RawFeed.self, from: data),
              !raw.activities.isEmpty else { return nil }
        let today = AssistantDate.todayDays()
        var seen = Set<String>()
        var items: [AssistantItem] = []
        items.reserveCapacity(raw.activities.count)
        var maxIdNum = 0
        for r in raw.activities {
            let title = r.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !r.id.isEmpty, !title.isEmpty, seen.insert(r.id).inserted else { continue }
            if let n = Int(r.id) { maxIdNum = max(maxIdNum, n) }
            let validToDays = AssistantDate.days(r.validTo) ?? Int.max
            // 已过期的不存（validTo < 今天）
            if validToDays < today { continue }
            let regionKind: Int
            if r.region.isEmpty || r.region.contains("全国") {
                regionKind = 0
            } else if r.region.contains("广西") {
                regionKind = 1
            } else {
                regionKind = 2
            }
            let hasOfficial = r.sources.contains { $0.hasPrefix("http") }
            items.append(AssistantItem(
                id: r.id, title: title, summary: r.summary, discount: r.discount,
                institution: r.institution, region: r.region, channel: r.channel,
                cardType: r.cardType, validFrom: r.validFrom, validTo: r.validTo,
                datePublished: r.datePublished, participation: r.participation,
                url: r.url, sources: r.sources,
                regionKind: regionKind,
                isCredit: r.cardType == "信用卡",
                hasOfficial: hasOfficial,
                hasLink: hasOfficial || r.url.hasPrefix("http"),
                validToDays: validToDays))
        }
        guard !items.isEmpty else { return nil }
        items.sort {
            if $0.datePublished != $1.datePublished { return $0.datePublished > $1.datePublished }
            return (Int($0.id) ?? 0) > (Int($1.id) ?? 0)
        }
        return AssistantCache(generatedAt: raw.generatedAt,
                              maxId: maxIdNum > 0 ? String(maxIdNum) : (items.first?.id ?? ""),
                              fetchedAt: Date().timeIntervalSince1970,
                              seenIds: [],
                              items: items)
    }

    // MARK: - 本地缓存文件

    static func loadCache() -> AssistantCache? {
        WoolStorage.load(AssistantCache.self, cacheFile)
    }

    /// 编码+写文件（调用方放后台队列，别在主线程编码几千条）
    static func saveCache(_ cache: AssistantCache) {
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? data.write(to: WoolStorage.file(cacheFile), options: .atomic)
    }

    static func clearCacheFile() {
        try? FileManager.default.removeItem(at: WoolStorage.file(cacheFile))
    }

    // MARK: - 新活动通知（多条合并一条汇总，不灌爆）

    static func notify(_ items: [AssistantItem]) {
        guard let first = items.first else { return }
        let content = UNMutableNotificationContent()
        content.title = "羊毛助手新活动"
        if items.count == 1 {
            content.body = first.institution.isEmpty ? first.title
                : "\(first.institution) \(first.title)"
        } else {
            content.body = "新增 \(items.count) 条：\(first.title) 等，打开 App 看"
        }
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "wool-assistant-\(Int(Date().timeIntervalSince1970))",
            content: content, trigger: nil))
    }

    // MARK: - 跨源去重（轻量预计算，后台一次算好存集合，列表行只查集合）

    struct DedupResult {
        var hiddenAssistantIds: Set<String> = []
        var mergedKanongTids: Set<String> = []
        var mergedOfficialTids: Set<String> = []
    }

    private static let stopWords = [
        "手机银行", "数字人民币", "信用卡", "储蓄卡", "借记卡", "立减金", "消费券",
        "云闪付", "微信支付", "支付宝", "银行", "农商", "活动", "优惠", "立减",
        "红包", "领取", "最高", "随机", "满减", "新人", "专享", "客户", "全国",
        "广西", "人人", "数币", "券", "元", "毛"
    ]

    /// 标题核心词：去平台名/常用词/数字标点，只留实质字
    private static func coreText(_ title: String, platform: String?) -> String {
        var s = title.lowercased()
        if let platform, !platform.isEmpty {
            s = s.replacingOccurrences(of: platform.lowercased(), with: "")
        }
        for w in stopWords {
            s = s.replacingOccurrences(of: w, with: "")
        }
        return String(s.unicodeScalars.filter {
            (0x4E00...0x9FA5).contains($0.value)
                || (0x61...0x7A).contains($0.value)
        }.map { Character($0) })
    }

    private static func bigrams(_ s: String) -> Set<String> {
        let chars = Array(s)
        guard chars.count >= 2 else { return s.isEmpty ? [] : [s] }
        var out = Set<String>()
        for i in 0..<(chars.count - 1) {
            out.insert(String([chars[i], chars[i + 1]]))
        }
        return out
    }

    private static let numberRegex = try? NSRegularExpression(
        pattern: "\\d+(?:\\.\\d+)?")

    /// 金额数字集合（38.00 和 38 算同一个）
    private static func numbers(in s: String) -> Set<String> {
        guard let re = numberRegex else { return [] }
        let ns = s as NSString
        var out = Set<String>()
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            var v = ns.substring(with: m.range)
            if v.contains(".") {
                while v.hasSuffix("0") { v.removeLast() }
                if v.hasSuffix(".") { v.removeLast() }
            }
            if !v.isEmpty, v != "0" { out.insert(v) }
        }
        return out
    }

    /// 羊毛条目与卡农帖：机构（平台名）+ 金额 + 标题核心词三者模糊命中才合并。
    /// 合并后隐藏羊毛条目，卡农行徽标显示「卡农·羊毛助手」，详情保留卡农。
    static func dedup(kanong: [WoolItem], assistant: [AssistantItem]) -> DedupResult {
        var result = DedupResult()
        guard !kanong.isEmpty, !assistant.isEmpty else { return result }
        struct KanongInfo {
            let tid: String
            let title: String
            let platform: String?
            let numbers: Set<String>
            let core: String
            let grams: Set<String>
        }
        var infos: [KanongInfo] = []
        infos.reserveCapacity(kanong.count)
        var byPlatform: [String: [Int]] = [:]
        var byNumber: [String: [Int]] = [:]
        for item in kanong {
            let platform = HighlightExtractor.platformName(in: item.title)
            let core = coreText(item.title, platform: platform)
            let info = KanongInfo(tid: item.tid, title: item.title, platform: platform,
                                  numbers: numbers(in: item.title),
                                  core: core, grams: bigrams(core))
            let idx = infos.count
            infos.append(info)
            if let platform { byPlatform[platform, default: []].append(idx) }
            for n in info.numbers { byNumber[n, default: []].append(idx) }
        }
        for a in assistant {
            let platform = HighlightExtractor.platformName(in: a.institution + " " + a.title)
            let nums = numbers(in: a.discount + " " + a.title)
            // 候选只取同平台或同金额的卡农帖，不全表两两比
            var candidates = Set<Int>()
            if let platform, let list = byPlatform[platform] { candidates.formUnion(list) }
            for n in nums {
                if let list = byNumber[n] { candidates.formUnion(list) }
            }
            if candidates.isEmpty { continue }
            let core = coreText(a.title, platform: platform)
            let grams = bigrams(core)
            if grams.isEmpty { continue }
            for idx in candidates {
                let k = infos[idx]
                // 机构命中：平台名相同，或卡农标题直接带机构名
                let institutionHit = (platform != nil && platform == k.platform)
                    || (!a.institution.isEmpty && k.title.contains(a.institution))
                guard institutionHit else { continue }
                // 金额命中：两边都有数字时必须有交集；羊毛没金额时标题要更像
                let amountHit = !nums.isEmpty && !nums.isDisjoint(with: k.numbers)
                if !nums.isEmpty && !amountHit { continue }
                // 标题核心词命中：二元组重合度，或一方核心词包含另一方
                let inter = grams.intersection(k.grams).count
                let union = grams.union(k.grams).count
                let jaccard = union > 0 ? Double(inter) / Double(union) : 0
                let containsHit = core.count >= 4 && k.core.count >= 4
                    && (core.contains(k.core) || k.core.contains(core))
                let titleHit = containsHit || jaccard >= (nums.isEmpty ? 0.5 : 0.3)
                guard titleHit else { continue }
                result.hiddenAssistantIds.insert(a.id)
                result.mergedKanongTids.insert(k.tid)
                if a.hasOfficial { result.mergedOfficialTids.insert(k.tid) }
                break
            }
        }
        return result
    }
}
