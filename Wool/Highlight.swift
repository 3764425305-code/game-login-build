import Foundation

/// 抓重点：规则提取平台/金额/类型 + 标题清理。不依赖 AI，提取不到不编造。
struct WoolHighlight {
    var platform: String?
    var amount: String?
    var type: String?
    var cleanTitle: String
    var hasAny: Bool { platform != nil || amount != nil || type != nil }
}

struct CommentKey: Identifiable, Codable {
    let category: String
    let author: String
    let text: String
    var id: String { category + author + text }
}

/// 一条完整评论（详情页全列表用），category 为分组：实测结果/领取条件/正常评论
struct PostComment: Codable {
    let author: String
    let text: String
    let category: String
}

enum HighlightExtractor {
    private static var cache: [String: WoolHighlight] = [:]
    private static var regexCache: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()
    /// 切后台释放重点缓存（回前台现算，不影响功能）
    static func clearCache() {
        lock.lock(); cache.removeAll(); regexCache.removeAll(); lock.unlock()
    }
    private static func regex(_ pattern: String) -> NSRegularExpression? {
        lock.lock(); defer { lock.unlock() }
        if let hit = regexCache[pattern] { return hit }
        guard let r = try? NSRegularExpression(pattern: pattern) else { return nil }
        if regexCache.count > 80 { regexCache.removeAll() }
        regexCache[pattern] = r
        return r
    }

    private static let platforms: [(String, String)] = [
        ("中国银行", "中行"), ("农业银行", "农行"), ("工商银行", "工行"), ("建设银行", "建行"),
        ("招商银行", "招行"), ("交通银行", "交行"), ("邮储银行", "邮储"), ("邮政储蓄", "邮储"),
        ("杭州银行", "杭州银行"), ("湖北银行", "湖北银行"), ("苏州银行", "苏州银行"),
        ("宁波银行", "宁波银行"), ("北京银行", "北京银行"), ("上海银行", "上海银行"),
        ("江苏银行", "江苏银行"), ("南京银行", "南京银行"), ("长沙银行", "长沙银行"),
        ("成都银行", "成都银行"), ("徽商银行", "徽商银行"), ("浙商银行", "浙商"),
        ("浦发银行", "浦发"), ("光大银行", "光大"), ("中信银行", "中信"), ("兴业银行", "兴业"),
        ("民生银行", "民生"), ("平安银行", "平安"), ("华夏银行", "华夏"), ("广发银行", "广发"),
        ("农商行", "农商"), ("农商", "农商"), ("中行", "中行"), ("农行", "农行"),
        ("工行", "工行"), ("建行", "建行"), ("招行", "招行"), ("招商", "招行"),
        ("交行", "交行"), ("交银", "交行"), ("浦发", "浦发"), ("光大", "光大"),
        ("浙商", "浙商"), ("邮储", "邮储"), ("微信", "微信"), ("京东", "京东"),
        ("支付宝", "支付宝"), ("制服宝", "支付宝"), ("云闪付", "云闪付"),
        ("抖音", "抖音"), ("美团", "美团"), ("饿了么", "饿了么"), ("拼多多", "拼多多"),
        ("淘宝", "淘宝"), ("华为", "华为"), ("丰收互联", "丰收互联"),
        ("部落冲突", "部落冲突"), ("大话西游", "大话西游"), ("乱世王者", "乱世王者"),
        ("仙境传说", "仙境传说"), ("粤友惠", "粤友惠"), ("自如", "自如"),
        ("常熟", "常熟银行"), ("娇娇", "交行"), ("宁波交通", "交行"), ("交通宁波", "交行"),
        ("暗区突围", "暗区突围")
    ]
    private static let types = ["立减金", "数字人民币", "数币", "红包", "回归", "签到", "抽奖",
                                "摇优惠", "测额", "新人礼", "见面礼", "企微", "投保", "游戏圈",
                                "邀请", "注册", "风险评估", "立减", "优惠券", "券", "劵",
                                "返现", "积分", "会员", "免费"]
    private static let cnNum: [String: Int] = ["一": 1, "二": 2, "两": 2, "三": 3, "四": 4,
                                               "五": 5, "六": 6, "七": 7, "八": 8, "九": 9, "十": 10]

    // MARK: - 分类板块（银行/游戏）：标题关键词判定，游戏关键词补全查漏，真实300条游戏27条无银行误入
    private static let bankKeywords = ["银行", "农商", "农信", "城商", "农行", "老农", "中行", "工行", "工商", "建行", "建设",
        "招行", "招商", "交行", "交银", "宁波交通", "交通宁波", "浦发", "光大", "浙商", "邮储",
        "邮政储蓄", "中信", "兴业", "民生", "华夏", "H夏", "广发", "广银", "众邦", "常熟",
        "丰收互联", "娇娇", "徽商", "晋商", "齐鲁", "泰隆", "稠州", "信用卡", "储蓄卡",
        "借记卡", "手机银行", "云闪付", "银闪付", "测额", "风险评估"]
    private static let bankSoftKeywords = ["立减金", "数币", "数字人民币"]
    private static let nonBankKeywords = ["微信", "支付宝", "制服宝", "京东", "抖音", "美团", "拼多多", "淘宝"]
    private static let gameKeywords = ["游戏", "手游", "端游", "页游", "网游", "电竞",
        "小游戏", "云游戏", "游戏圈", "游戏中心", "王者", "和平精英",
        "刺激战场", "暗区", "三角洲", "使命召唤", "无畏契约", "瓦罗兰特",
        "英雄联盟", "联盟手游", "云顶之弈", "金铲铲", "穿越火线", "地下城",
        "dnf", "赛丽亚", "部落冲突", "皇室战争", "海岛奇兵", "大话西游",
        "梦幻西游", "乱世王者", "仙境传说", "原神", "崩坏", "星穹铁道",
        "绝区零", "鸣潮", "幻塔", "逆水寒", "燕云十六声", "永劫无间",
        "蛋仔", "元梦之星", "第五人格", "明日方舟", "阴阳师", "率土之滨",
        "三国志战略版", "万国觉醒", "三国杀", "传奇", "热血传奇", "魔兽",
        "炉石", "守望先锋", "问道", "诛仙", "天龙八部", "倩女幽魂",
        "一梦江湖", "明日之后", "迷你世界", "我的世界", "minecraft", "植物大战僵尸",
        "保卫萝卜", "天天爱消除", "开心消消乐", "消消乐", "捕鱼", "斗罗大陆",
        "修仙", "贪玩", "侠盗猎车", "gta", "黑神话", "怪物猎人",
        "街霸", "拳皇", "火影忍者", "宝可梦", "口袋妖怪", "洛克王国",
        "摩尔庄园", "奥比岛", "赛尔号", "弹弹堂", "冒险岛", "跑跑卡丁车",
        "极品飞车", "qq飞车", "劲舞团", "qq炫舞", "炫舞", "天天酷跑",
        "斗地主", "掼蛋", "麻将", "恋与深空", "恋与制作人", "光与夜之恋",
        "未定事件簿", "世界之外", "闪耀暖暖", "无限暖暖", "以闪亮之名", "少女前线",
        "碧蓝航线", "战双帕弥什", "重返未来", "尘白禁区", "影之刃", "忍者必须死",
        "羊了个羊", "合成大西瓜", "抓大鹅", "咸鱼之王", "寻道大千", "心悦",
        "wegame", "steam", "taptap", "任天堂", "switch", "ps5",
        "xbox", "腾讯游戏", "网易游戏", "米哈游", "三七互娱", "完美世界",
        "4399", "7k7k", "q币", "点券", "代币券", "皮肤",
        "首充", "氪金", "抽卡", "十连", "战令", "赛季",
        "排位", "段位", "公会", "副本", "公测", "内测",
        "删档", "不删档", "开服", "新服", "区服", "代练",
        "陪玩", "上分", "王者营地", "回归奖励", "注册/回归", "回归活动",
        "足球世界", "fc足球", "云游", "新/回归"]

    static func isBank(title: String) -> Bool {
        if bankKeywords.contains(where: { title.contains($0) }) { return true }
        // 立减金/数币多半是银行活动，但微信/支付宝那种不算银行
        return bankSoftKeywords.contains(where: { title.contains($0) })
            && !nonBankKeywords.contains(where: { title.contains($0) })
    }
    static func isGame(title: String) -> Bool {
        let t = title.lowercased()
        return gameKeywords.contains(where: { t.contains($0) })
    }

    static func extract(title: String) -> WoolHighlight {
        lock.lock(); let hit = cache[title]; lock.unlock()
        if let hit { return hit }
        let clean = cleanTitle(title)
        let h = WoolHighlight(platform: platform(in: clean),
                              amount: amount(in: clean),
                              type: type(in: clean),
                              cleanTitle: clean)
        lock.lock()
        if cache.count > 200 { cache.removeAll() }
        cache[title] = h
        lock.unlock()
        return h
    }

    /// 标题缺的重点从正文补（标题+内容两处）
    static func merged(title: String, body: String) -> WoolHighlight {
        var h = extract(title: title)
        if h.platform == nil { h.platform = platform(in: body) }
        if h.amount == nil { h.amount = amount(in: body) }
        if h.type == nil { h.type = type(in: body) }
        return h
    }

    static func cleanTitle(_ raw: String) -> String {
        var s = raw
        s = replace(s, "#小程序://\\S+", "")
        s = replace(s, "https?://\\S+", "")
        s = replace(s, "【([^】]*)】", "$1")
        let junk = ["哪位老哥帮看看这活动是哪里的[，,]?", "刚收到短信[，,]?", "中行待机状态",
                    "福利到[，,]?点击手机银行链接领取", "仅限受邀客户[！!]*", "您的专属",
                    "已就绪[，,]?数量有限[，,]?先到先得?", "兄弟们可以试试看[，,]?",
                    "老哥们[，,]?", "感谢前面老哥分享", "数量有限[，,]?先到先",
                    "中国银行中国银行"]
        for (i, p) in junk.enumerated() {
            s = replace(s, p, i == junk.count - 1 ? "中国银行" : "")
        }
        s = replace(s, "([！!？?。])\\1+", "$1")
        s = replace(s, "\\s+", " ")
        return s.trimmingCharacters(in: CharacterSet(charactersIn: " ，,。！!#"))
    }

    /// 平台/机构短名（跨源去重用，只查平台不跑金额等正则）
    static func platformName(in s: String) -> String? { platform(in: s) }

    private static func platform(in s: String) -> String? {
        for (k, v) in platforms where s.contains(k) { return v }
        if let g = groups("([\\u4e00-\\u9fa5]{2,4}(?:银行|农商))", in: s), let first = g.first {
            return first
        }
        return nil
    }

    private static func type(in s: String) -> String? {
        for k in types where s.contains(k) {
            if k == "数字人民币" { return "数币" }
            if k == "劵" || k == "优惠券" { return "券" }
            return k
        }
        return nil
    }

    private static func amount(in s: String) -> String? {
        if let g = groups("(\\d{2,})\\s*[-减]\\s*(\\d+(?:\\.\\d+)?)(?!\\d)", in: s),
           g.count == 2, let base = Double(g[0]), base >= 50 {
            return "满\(g[0])减\(g[1])"
        }
        if let g = groups("(?<![\\d.])[-减]\\s*(\\d+(?:\\.\\d+)?)(?!\\d)", in: s), let v = g.first {
            return "减\(v)"
        }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*买\\s*(\\d+(?:\\.\\d+)?)", in: s), g.count == 2 {
            return "\(g[0])买\(g[1])"
        }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*[＊*x×]\\s*(\\d+)", in: s), g.count == 2 {
            return "\(g[0])×\(g[1])"
        }
        if let g = groups("(?:送|中了?)\\s*[两二]个\\s*(\\d+(?:\\.\\d+)?)", in: s), let v = g.first {
            return "\(v)元×2"
        }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*Q币", in: s), let v = g.first {
            return "\(v)Q币"
        }
        if let g = groups("人人\\s*(\\d+(?:\\.\\d+)?)(?![\\d.])", in: s), let v = g.first {
            return "\(v)元"
        }
        // 同数字元优先于毛（人人5毛=5元立减金）
        let yuan = groups("(\\d+(?:\\.\\d+)?)\\s*(?:元|块钱|块)", in: s)?.first
        let mao = groups("(\\d+(?:\\.\\d+)?)\\s*毛", in: s)?.first
        if let yuan, let mao, yuan == mao { return "\(yuan)元" }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*(元|块钱|块|毛)", in: s), g.count == 2 {
            return "\(g[0])\(g[1] == "毛" ? "毛" : "元")"
        }
        if let g = groups("([一二两三四五六七八九十])\\s*(毛|块|元)", in: s), g.count == 2,
           let n = cnNum[g[0]] {
            return "\(n)\(g[1] == "毛" ? "毛" : "元")"
        }
        if let g = groups("(?:立减金?|红包|券|劵|领|得|送|秒|最高|最低|中了?|拿下|润|返)\\s*(\\d+(?:\\.\\d+)?)(?![\\d.])", in: s),
           let v = g.first {
            return "\(v)元"
        }
        if let g = groups("(\\d+(?:\\.\\d+)?)\\s*(?:润|大毛|拿下)", in: s), let v = g.first {
            return "\(v)元"
        }
        if let g = groups("(?:银行|农商|中行|农行|工行|建行|招行|交行|浦发|光大|浙商|微信|京东|企微|娇娇|交通)\\D{0,4}?(\\d+(?:\\.\\d+)?)(?![\\d.])", in: s),
           let v = g.first, let d = Double(v), d <= 1000 {
            return "\(v)元"
        }
        return nil
    }

    // MARK: - 评论重点

    private static let commentRules: [(String, String)] = [
        ("实测结果", "反申请|扣回|拉闸|失效|领完|没了|结束了|已结束|别试了|黄了"),
        ("领取条件", "特邀|受邀|上海卡|浙江|宁波卡|本地|线下|电子卡|二类|新人|首绑|实名|开通|绑定|需要|得去|要本金|本金|上限|非柜"),
        ("实测结果", "已领|领到|到账|拿下|成功|感谢|拉出来|优惠了|没次数|完成不了|不给|不行|没有|没这个|三笔|秒领|秒到"),
        ("领取条件", "入口|小程序|链接发|搜")
    ]

    /// comments: (评论人, 评论原文)；只留重点句，不逐条倾倒
    static func commentKeys(_ comments: [(author: String, text: String, links: [String])]) -> [CommentKey] {
        var out: [CommentKey] = []
        var seen = Set<String>()
        var perCategory: [String: Int] = [:]
        for c in comments {
            let text = cleanComment(c.text)
            // 入口链接单独收
            for link in c.links where !seen.contains(link) && (perCategory["入口链接"] ?? 0) < 3 {
                seen.insert(link)
                perCategory["入口链接", default: 0] += 1
                out.append(CommentKey(category: "入口链接", author: c.author, text: link))
            }
            if text.isEmpty || text.count > 80 { continue }
            for (category, pattern) in commentRules {
                if groups(pattern, in: text) != nil || text.range(of: pattern, options: .regularExpression) != nil {
                    let key = category + text
                    if seen.contains(key) || (perCategory[category] ?? 0) >= 3 { break }
                    seen.insert(key)
                    perCategory[category, default: 0] += 1
                    out.append(CommentKey(category: category, author: c.author, text: text))
                    break
                }
            }
            if out.count >= 10 { break }
        }
        return out
    }

    // 评论三组分类：实测结果（到账/抽中/感谢多少/谢谢参与/反申请/拉黑/坑等实际结果）、
    // 领取条件（资格/入口/特邀/代码/能不能玩/地区卡种限制/步骤）、正常评论（其余）。
    // 一条只进一组；实测与领取都命中时按主旨判：问入口/代码/能不能的归领取条件，其余归实测结果。
    private static let conditionPattern = "入口|小程序|链接|代码|怎么领|如何领|领法|步骤|路径|搜|搜索|资格|特邀|受邀|邀请|新人|新户|首绑|首充|实名|绑定|开通|激活|申请|参加|报名|提交|需要|得去|要去|线下|柜台|网点|本地|地区|不含|不包括|除外|实体卡|二类|一类|电子卡|本金|上限|非柜|限制|条件|门槛|仅限|只限|专享|客户|持有|名下|社保卡|进不去|参加不了|能玩|能参加|可以参加|数币支付|支付|领取"
    private static let resultPattern = "反申请|扣回|拉闸|失效|领完|没次数|完成不了|秒领|秒到|到账|已领|领到|拿下|成功|失败|中奖|没中|谢谢参与|保底|拉黑|黑名单|感谢|谢谢|实测|到手|抽中|中了|黄了|没了|结束了|已结束|别试了"
    private static let resultWeakPattern = "结束|截止|到期|过期|不行|不给|没有|坑|注意|小心|别|不要|立减|红包|券|毛|元|块|人人|明天|后天|今天|今晚|早上|马上|干过|干了|搞定|\\d+\\s*(元|毛|块)|\\d+号"
    private static let conditionAskPattern = "代码|入口|链接|怎么|如何|能不能|要不要|吗"

    static func classifyComment(text: String, links: [String]) -> String {
        if !links.isEmpty { return "领取条件" }
        let t = cleanComment(text)
        let isCondition = t.range(of: conditionPattern, options: .regularExpression) != nil
        let isResult = t.range(of: resultPattern, options: .regularExpression) != nil
        if isCondition && isResult {
            return t.range(of: conditionAskPattern, options: .regularExpression) != nil
                ? "领取条件" : "实测结果"
        }
        if isCondition { return "领取条件" }
        if isResult { return "实测结果" }
        if t.range(of: resultWeakPattern, options: .regularExpression) != nil { return "实测结果" }
        return "正常评论"
    }

    /// 旧缓存分类归一：旧「重点」按新规则重分，旧标签映射到三组
    static func normalizeCategory(text: String, category: String) -> String {
        switch category {
        case "实测结果", "领取条件", "正常评论": return category
        case "失效/拉闸": return "实测结果"
        case "入口", "入口链接": return "领取条件"
        default: return classifyComment(text: text, links: [])
        }
    }

    static func cleanComment(_ raw: String) -> String {
        var s = raw
        // 引用回复：只留最后一行自己的话
        if s.contains("发表于") {
            s = replace(s, "回复\\s*\\S+\\s*发表于\\s*[\\d-]{10}\\s*[\\d:]{5}", "")
            let lines = s.components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            s = lines.last ?? ""
        }
        s = replace(s, "\\s+", " ")
        return s.trimmingCharacters(in: CharacterSet(charactersIn: " ，,。"))
    }

    // MARK: - 正则工具

    private static func replace(_ s: String, _ pattern: String, _ template: String) -> String {
        // 正则只编译一次缓存复用，600条标题不再反复编译
        guard let r = regex(pattern) else { return s }
        return r.stringByReplacingMatches(
            in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
    }

    private static func groups(_ pattern: String, in s: String) -> [String]? {
        guard let regex = regex(pattern) else { return nil }
        let ns = s as NSString
        guard let m = regex.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else {
            return nil
        }
        var out: [String] = []
        for i in 1..<m.numberOfRanges {
            let r = m.range(at: i)
            out.append(r.location == NSNotFound ? "" : ns.substring(with: r))
        }
        return out
    }
}
