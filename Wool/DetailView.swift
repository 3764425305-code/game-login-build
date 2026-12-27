import SwiftUI
import UIKit
import Vision
import ImageIO

struct ThreadDetail: Codable {
    var text: String = ""
    var links: [String] = []
    var images: [String] = []
    var author: String?
    var commentKeys: [CommentKey] = []
    var commentCount: Int = 0
    /// 完整评论列表（旧缓存没有此字段为 nil，打开时自动刷新补上）
    var comments: [PostComment]?
    /// 原帖评论总数（全部评论 N），解析不到为 nil
    var commentTotal: Int?
}

/// 详情持久保存：正文/评论重点/链接/图片地址存本地文件，关 App 重开还在，断网能看。
/// 磁盘上限 200 条一条一文件，内存只留最近 12 条；旧版缓存自动迁移。
enum DetailCache {
    struct Entry: Codable { let at: Double; let detail: ThreadDetail }
    static let maxEntries = 200
    /// 内存只留最近 12 条详情（旧版 200 条全量常驻，是后台被杀大户）；磁盘仍存 200 条
    private static let maxMemEntries = 12
    private static let lock = NSLock()
    private static var mem: [String: Entry] = [:]
    private static var memOrder: [String] = []
    private static var migrated = false

    private static var dir: URL {
        let d = WoolStorage.dir.appendingPathComponent("details", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    private static func file(_ tid: String) -> URL {
        let safe = tid.filter { $0.isNumber || $0.isLetter || $0 == "-" || $0 == "_" }
        return dir.appendingPathComponent("\(safe).json")
    }
    /// 旧版单文件 details.json / UserDefaults 一次性迁移成一条一文件，迁移完删旧文件
    private static func migrateIfNeeded() {
        lock.lock(); let done = migrated; migrated = true; lock.unlock()
        guard !done else { return }
        var all = WoolStorage.load([String: Entry].self, "details.json") ?? [:]
        if all.isEmpty {
            for (k, v) in UserDefaults.standard.dictionaryRepresentation()
            where k.hasPrefix("detail_") {
                if let data = v as? Data,
                   let e = try? JSONDecoder().decode(Entry.self, from: data) {
                    all[String(k.dropFirst(7))] = e
                }
            }
        }
        if !all.isEmpty {
            for (tid, e) in all {
                if let data = try? JSONEncoder().encode(e) {
                    try? data.write(to: file(tid), options: .atomic)
                }
            }
            try? FileManager.default.removeItem(at: WoolStorage.file("details.json"))
        }
    }
    private static func memPut(_ tid: String, _ e: Entry) {
        lock.lock(); defer { lock.unlock() }
        mem[tid] = e
        memOrder.removeAll { $0 == tid }
        memOrder.append(tid)
        while memOrder.count > maxMemEntries {
            mem.removeValue(forKey: memOrder.removeFirst())
        }
    }
    static func cached(_ tid: String) -> ThreadDetail? {
        migrateIfNeeded()
        lock.lock(); let hit = mem[tid]; lock.unlock()
        if let hit { memPut(tid, hit); return hit.detail }
        guard let data = try? Data(contentsOf: file(tid)),
              let e = try? JSONDecoder().decode(Entry.self, from: data) else { return nil }
        memPut(tid, e)
        return e.detail
    }
    static func isFresh(_ tid: String) -> Bool {
        migrateIfNeeded()
        lock.lock(); let hit = mem[tid]; lock.unlock()
        if let hit { return Date().timeIntervalSince1970 - hit.at < 1800 }
        let attrs = try? FileManager.default.attributesOfItem(atPath: file(tid).path)
        guard let mtime = attrs?[.modificationDate] as? Date else { return false }
        return Date().timeIntervalSince(mtime) < 1800
    }
    static func store(_ tid: String, _ detail: ThreadDetail) {
        migrateIfNeeded()
        let e = Entry(at: Date().timeIntervalSince1970, detail: detail)
        memPut(tid, e)
        if let data = try? JSONEncoder().encode(e) {
            let url = file(tid)
            DispatchQueue.global(qos: .utility).async {
                try? data.write(to: url, options: .atomic)
                pruneDisk()
            }
        }
        if let author = detail.author {
            UserDefaults.standard.set(author, forKey: "author_\(tid)")
        }
    }
    /// 磁盘上限 200 条，超了删最旧（按文件时间，不读内容）
    private static func pruneDisk() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: [.contentModificationDateKey]),
              files.count > maxEntries else { return }
        let sorted = files.sorted {
            let a = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let b = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return a < b
        }
        for f in sorted.prefix(files.count - maxEntries) { try? fm.removeItem(at: f) }
    }
    static func clearOlderThan(days: Int, fav: Set<String>) {
        migrateIfNeeded()
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        let fm = FileManager.default
        for f in (try? fm.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [] {
            let tid = f.deletingPathExtension().lastPathComponent
            if fav.contains(tid) { continue }
            let mtime = (try? f.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            if mtime < cutoff { try? fm.removeItem(at: f) }
        }
        lock.lock(); mem = [:]; memOrder = []; lock.unlock()
    }
    static func clearAll() {
        lock.lock(); mem = [:]; memOrder = []; lock.unlock()
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.removeItem(at: WoolStorage.file("details.json"))
        try? FileManager.default.removeItem(at: WoolStorage.file("items.json"))
        try? FileManager.default.removeItem(at: WoolStorage.file("marks.json"))
        for k in UserDefaults.standard.dictionaryRepresentation().keys
        where k.hasPrefix("detail_") || k.hasPrefix("author_") || k == "cachedItems" || k == "seenTids" {
            UserDefaults.standard.removeObject(forKey: k)
        }
    }
    /// 列表下拉刷新后：已缓存详情全部标记过期（不清数据），下次点进重新拉最新评论
    static func markAllStale() {
        migrateIfNeeded()
        lock.lock()
        for (tid, e) in mem { mem[tid] = Entry(at: 0, detail: e.detail) }
        lock.unlock()
        let old = Date().addingTimeInterval(-3600)
        let fm = FileManager.default
        for f in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] {
            try? fm.setAttributes([.modificationDate: old], ofItemAtPath: f.path)
        }
    }
    /// 切后台释放：内存详情清空（磁盘保存不受影响）
    static func releaseMemory() {
        lock.lock(); mem = [:]; memOrder = []; lock.unlock()
    }
    static func fetch(_ tid: String) async -> ThreadDetail? {
        var fallback = URLComponents(string: "https://api.allorigins.win/raw")!
        fallback.queryItems = [URLQueryItem(
            name: "url", value: "https://www.51kanong.com/xyk-\(tid)-1.htm")]
        let urls = [
            "https://app.kiko.loc.cc:8443/kanong/xyk-\(tid)-1.htm",
            fallback.url!.absoluteString
        ]
        for (idx, u) in urls.enumerated() {
            if Task.isCancelled { return nil }
            guard let url = URL(string: u) else { continue }
            var req = URLRequest(url: url)
            req.timeoutInterval = idx == 0 ? 5 : 6
            if let (data, resp) = try? await WoolNet.session.data(for: req),
               let http = resp as? HTTPURLResponse, http.statusCode == 200,
               data.count > 200, data.count < 2 * 1024 * 1024,
               let html = String(data: data, encoding: .utf8) {
                let parsed = ThreadParser.parse(html: html)
                store(tid, parsed)
                return parsed
            }
        }
        return nil
    }
}

struct DetailView: View {
    let item: WoolItem
    var isFav: Bool = false
    var onToggleFav: () -> Void = {}
    var onRead: () -> Void = {}
    var sourceText: String = "来源：卡农"
    var hasOfficialEntry: Bool = false
    @State private var fav = false
    @State private var detail: ThreadDetail?
    @State private var loading = true
    @State private var loadFailed = false
    @State private var qrLinks: [String] = []
    @State private var qrChecked = false
    @State private var ocrText: String?
    @State private var ocrLoading = false
    @State private var copied: String?
    @State private var commentText = ""
    @State private var commentSending = false
    @State private var commentMsg: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 抓重点卡片：平台/金额/类型/发帖人/时间
                let hl = HighlightExtractor.merged(title: item.title, body: detail?.text ?? "")
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        if let amount = hl.amount {
                            Text(amount)
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundColor(WoolTheme.amount)
                        }
                        if let platform = hl.platform { keyTag(platform, WoolTheme.orange, big: true) }
                        if let type = hl.type { keyTag(type, WoolTheme.pink) }
                    }
                    Text(hl.cleanTitle.isEmpty ? "（无标题）" : hl.cleanTitle)
                        .font(.title3.bold())
                    HStack(spacing: 10) {
                        if let author = detail?.author
                            ?? UserDefaults.standard.string(forKey: "author_\(item.tid)") {
                            Label(author, systemImage: "person")
                        }
                        Label(WoolDate.text(item.date), systemImage: "clock")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    HStack(spacing: 7) {
                        keyTag(sourceText, WoolTheme.orange)
                        if hasOfficialEntry {
                            keyTag("含官方入口", WoolTheme.pink)
                        }
                    }
                }

                if loading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在拉正文…").foregroundColor(.secondary)
                    }
                } else if loadFailed {
                    Text("正文拉不到（中转暂时不通），点打开原帖看。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    originalPostButton
                } else if let detail {
                    if !detail.text.isEmpty {
                        sectionTitle("楼主正文")
                        Text(detail.text)
                            .font(.body)
                            .textSelection(.enabled)
                    }
                    // 活动链接紧跟正文，一键复制；旧缓存也从正文现提
                    let actLinks = Array(NSOrderedSet(array:
                        detail.links + ThreadParser.textLinks(detail.text))) as? [String] ?? detail.links
                    if !actLinks.isEmpty {
                        sectionTitle("活动链接（点复制）")
                        ForEach(actLinks, id: \.self) { link in
                            linkRow(title: link.hasPrefix("#小程序") ? "小程序" : nil, url: link)
                        }
                    }
                    // 完整评论列表：实测结果/领取条件/正常评论三组，组标题带各自条数
                    if let comments = detail.comments {
                        let total = detail.commentTotal ?? comments.count
                        sectionTitle(total > comments.count
                            ? "评论（共 \(total) 条，已显示 \(comments.count) 条）"
                            : "评论（共 \(total) 条）")
                        if comments.isEmpty {
                            Text("暂无评论").font(.footnote).foregroundColor(.secondary)
                        } else {
                            ForEach(["实测结果", "领取条件", "正常评论"], id: \.self) { cat in
                                let group = comments.filter {
                                    HighlightExtractor.normalizeCategory(text: $0.text, category: $0.category) == cat
                                }
                                if !group.isEmpty {
                                    HStack(spacing: 8) {
                                        keyTag(cat, cat == "正常评论" ? WoolTheme.pink : WoolTheme.orange)
                                        Text("\(group.count) 条")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    ForEach(Array(group.enumerated()), id: \.offset) { _, c in
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 8) {
                                                Text(c.author).font(.subheadline.bold())
                                                if cat != "正常评论" {
                                                    keyTag(cat, WoolTheme.orange)
                                                }
                                            }
                                            Text(c.text.isEmpty ? "（图片评论）" : c.text)
                                                .font(.subheadline)
                                                .textSelection(.enabled)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, 2)
                                    }
                                }
                            }
                            if total > comments.count {
                                Text("其余评论在原帖下一页，点打开原帖看。")
                                    .font(.footnote).foregroundColor(.secondary)
                            }
                        }
                    } else {
                        // 旧缓存还没完整评论：先显示旧重点，后台刷新补全
                        sectionTitle("评论（共 \(detail.commentCount) 条）")
                        Text("正在补全评论内容…").font(.footnote).foregroundColor(.secondary)
                        ForEach(detail.commentKeys.filter { $0.category != "入口链接" }) { k in
                            HStack(alignment: .top, spacing: 8) {
                                keyTag(HighlightExtractor.normalizeCategory(text: k.text, category: k.category), WoolTheme.orange)
                                Text("\(k.author)：\(k.text)").font(.subheadline)
                            }
                        }
                    }
                    originalPostButton
                    if !qrLinks.isEmpty {
                        sectionTitle("二维码解析链接")
                        ForEach(qrLinks, id: \.self) { link in
                            linkRow(title: nil, url: link)
                        }
                    } else if qrChecked && !detail.images.isEmpty {
                        Text("图片里的二维码没解析出链接，可点原帖长按图片识别。")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    if !detail.images.isEmpty {
                        sectionTitle("帖子图片")
                        ForEach(detail.images.prefix(4), id: \.self) { img in
                            if let url = URL(string: img) {
                                PostImageView(url: url)
                            }
                        }
                        Button {
                            Task { await runOCR(images: Array(detail.images.prefix(2))) }
                        } label: {
                            HStack(spacing: 7) {
                                if ocrLoading { ProgressView().tint(.white) }
                                else { Image(systemName: "sparkles").font(.system(size: 14, weight: .bold)) }
                                Text(ocrLoading ? "AI认图中…" : "AI认图（读图片里的字）")
                                    .font(.subheadline.bold())
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(WoolTheme.gradient))
                            .shadow(color: WoolTheme.pink.opacity(0.35), radius: 9, y: 4)
                            .opacity(ocrLoading ? 0.75 : 1)
                        }
                        .buttonStyle(PressableStyle())
                        .disabled(ocrLoading)
                        if let ocrText {
                            Text(ocrText)
                                .font(.body)
                                .textSelection(.enabled)
                                .padding(10)
                                .background(Color.secondary.opacity(0.1))
                                .cornerRadius(8)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
            .padding(.horizontal, 12)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("羊毛详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    fav.toggle()
                    onToggleFav()
                } label: {
                    Image(systemName: fav ? "star.fill" : "star")
                        .foregroundColor(WoolTheme.orange)
                }
            }
        }
        .onAppear { fav = isFav }
        .overlay(alignment: .bottom) {
            if let copied {
                Text(copied)
                    .font(.footnote)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(16)
                    .padding(.bottom, 24)
            }
        }

        .safeAreaInset(edge: .bottom) { commentBar }
        .task { await load() }
        .task {
            // 转场完成后再标已读，避免点击瞬间改列表状态打断 push
            try? await Task.sleep(nanoseconds: 600_000_000)
            onRead()
        }
    }


    /// 底部评论栏：没填 Cookie 时提示先去设置填
    private var commentBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let commentMsg {
                Text(commentMsg)
                    .font(.footnote)
                    .foregroundColor(commentMsg.hasPrefix("评论成功") ? .green : .red)
            }
            HStack(spacing: 10) {
                TextField("写评论…", text: $commentText, axis: .vertical)
                    .lineLimit(1...3)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                    .overlay(Capsule().stroke(Color.primary.opacity(0.06), lineWidth: 1))
                    .disabled(commentSending)
                Button {
                    Task { await sendComment() }
                } label: {
                    HStack(spacing: 5) {
                        if commentSending { ProgressView().tint(.white).controlSize(.small) }
                        Text(commentSending ? "发送中" : "发送")
                            .font(.subheadline.bold())
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(WoolTheme.gradient))
                    .opacity(commentSending
                             || commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                             ? 0.55 : 1)
                }
                .buttonStyle(PressableStyle())
                .disabled(commentSending
                          || commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private func sendComment() async {
        let text = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !commentSending else { return }
        guard let cookie = KanongCookie.load() else {
            commentMsg = "先去设置里填卡农 Cookie"
            return
        }
        commentSending = true
        commentMsg = nil
        let fail = await KanongComment.post(tid: item.tid, content: text, cookie: cookie)
        if let fail {
            commentSending = false
            commentMsg = fail
            return
        }
        // 成功：先把自己刚发的加进本地列表马上显示（中转有缓存，拉回的可能还是旧的），
        // 再强制拉一遍最新详情；拉回的条数不少于本地才替换，旧的就不覆盖。
        commentText = ""
        commentMsg = "评论成功，正在刷新…"
        var optimistic = detail
        if var d = detail {
            var list = d.comments ?? []
            if list.last?.text != text {
                list.append(PostComment(
                    author: "我（刚发）", text: text,
                    category: HighlightExtractor.classifyComment(text: text, links: [])))
                d.comments = list
                d.commentTotal = max(d.commentTotal ?? 0, list.count)
                d.commentCount = d.commentTotal ?? list.count
            }
            optimistic = d
            detail = d
            DetailCache.store(item.tid, d)
        }
        let fresh = await DetailCache.fetch(item.tid)
        commentSending = false
        if let fresh {
            let freshCount = fresh.comments?.count ?? 0
            let localCount = optimistic?.comments?.count ?? 0
            if freshCount >= localCount {
                detail = fresh
                await decodeQR(fresh)
            } else if let optimistic {
                // 中转缓存还是旧的，保留本地刚发的，别被旧数据覆盖
                DetailCache.store(item.tid, optimistic)
            }
            commentMsg = "评论成功"
        } else {
            commentMsg = "评论成功，刷新失败，稍后重进看看"
        }
    }

    private func keyTag(_ text: String, _ color: Color, big: Bool = false) -> some View {
        Text(text)
            .font(big ? .system(size: 14, weight: .bold) : .caption.bold())
            .foregroundColor(color)
            .padding(.horizontal, big ? 10 : 8)
            .padding(.vertical, big ? 5 : 4)
            .background(Capsule().fill(color.opacity(0.12)))
            .overlay(Capsule().stroke(color.opacity(0.2), lineWidth: 1))
    }

    private func sectionTitle(_ text: String) -> some View {
        HStack(spacing: 7) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(WoolTheme.gradient)
                .frame(width: 4, height: 17)
            Text(text).font(.headline)
        }
    }

    /// 原帖只留一个打开按钮，不显示链接文字、不复制
    private var originalPostButton: some View {
        Link(destination: item.originalURL) {
            Label("打开原帖", systemImage: "arrow.up.right")
                .font(.footnote.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(WoolTheme.gradient))
                .shadow(color: WoolTheme.pink.opacity(0.3), radius: 7, y: 3)
        }
        .buttonStyle(PressableStyle())
    }

    private func linkRow(title: String?, url: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let title {
                Text(title).font(.headline)
            }
            Text(url)
                .font(.footnote)
                .foregroundColor(.blue)
                .lineLimit(2)
                .textSelection(.enabled)
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = url
                    copied = url.hasPrefix("#小程序") ? "已复制，粘贴到微信打开" : "已复制"
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        copied = nil
                    }
                } label: {
                    Label("复制", systemImage: "doc.on.doc.fill")
                        .font(.footnote.bold())
                        .foregroundStyle(WoolTheme.gradient)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(WoolTheme.orange.opacity(0.12)))
                        .overlay(Capsule().stroke(WoolTheme.orange.opacity(0.22), lineWidth: 1))
                }
                .buttonStyle(PressableStyle())
                if let u = URL(string: url), u.scheme == "http" || u.scheme == "https" {
                    Link(destination: u) {
                        Label("打开", systemImage: "arrow.up.right")
                            .font(.footnote.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(WoolTheme.gradient))
                            .shadow(color: WoolTheme.pink.opacity(0.3), radius: 7, y: 3)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }

    private func load() async {
        if let hit = DetailCache.cached(item.tid) {
            detail = hit
            loading = false
            await decodeQR(hit)
            // 旧缓存没有完整评论时即使新鲜也刷新补上
            if DetailCache.isFresh(item.tid) && hit.comments != nil { return }
            // 缓存先看，后台刷新一遍
            if let fresh = await DetailCache.fetch(item.tid) {
                detail = fresh
                await decodeQR(fresh)
            }
            return
        }
        let fetched = await DetailCache.fetch(item.tid)
        loading = false
        guard let fetched else {
            loadFailed = true
            qrChecked = true
            return
        }
        detail = fetched
        await decodeQR(fetched)
    }

    private func decodeQR(_ d: ThreadDetail) async {
        if !d.images.isEmpty {
            qrLinks = await QRDecoder.decode(imageURLs: Array(d.images.prefix(4)))
        }
        qrChecked = true
    }

    private func runOCR(images: [String]) async {
        ocrLoading = true
        defer { ocrLoading = false }
        guard let url = URL(string: "https://app.kiko.loc.cc:8443/api/kanong/ocr") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 35
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["images": images])
        do {
            let (data, resp) = try await WoolNet.session.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200,
                  let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = obj["results"] as? [[String: Any]] else {
                ocrText = "AI认图失败，稍后再试"
                return
            }
            let parts = results.compactMap { r -> String? in
                guard (r["ok"] as? Bool) == true, let t = r["text"] as? String, !t.isEmpty else { return nil }
                return t
            }
            ocrText = parts.isEmpty ? "AI没认出字" : parts.joined(separator: "\n")
        } catch {
            ocrText = "AI认图失败，稍后再试"
        }
    }
}

/// 羊毛助手活动详情：摘要字段 + 参与步骤 + 官方入口/详情页按钮，无评论栏。
/// 全文规则不在本地存，点详情页去网页看。
struct AssistantDetailView: View {
    let item: AssistantItem
    var isFav: Bool = false
    var onToggleFav: () -> Void = {}
    var onRead: () -> Void = {}
    @State private var fav = false
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        if !item.discount.isEmpty {
                            Text(item.discount)
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundColor(WoolTheme.amount)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        if !item.institution.isEmpty {
                            keyTag(item.institution, WoolTheme.orange, big: true)
                        }
                    }
                    Text(item.title.isEmpty ? "（无标题）" : item.title)
                        .font(.title3.bold())
                    HStack(spacing: 7) {
                        keyTag("来源：羊毛助手", WoolTheme.pink)
                        if item.hasOfficial {
                            keyTag("含官方入口", WoolTheme.orange)
                        }
                    }
                }

                if !item.summary.isEmpty {
                    sectionTitle("活动摘要")
                    Text(item.summary)
                        .font(.body)
                        .textSelection(.enabled)
                }

                sectionTitle("活动信息")
                VStack(alignment: .leading, spacing: 8) {
                    infoRow("机构", item.institution)
                    infoRow("地区", item.region)
                    infoRow("渠道", item.channel)
                    infoRow("卡种", item.cardType)
                    infoRow("优惠", item.discount)
                    infoRow("有效期", validityText)
                }

                if !item.participation.isEmpty {
                    sectionTitle("参与步骤")
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .foregroundColor(.white)
                                    .frame(width: 20, height: 20)
                                    .background(Circle().fill(WoolTheme.gradient))
                                Text(step)
                                    .font(.body)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    if let official = item.officialURL {
                        Link(destination: official) {
                            Label("打开官方入口", systemImage: "checkmark.seal.fill")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Capsule().fill(WoolTheme.gradient))
                                .shadow(color: WoolTheme.pink.opacity(0.3), radius: 7, y: 3)
                        }
                        .buttonStyle(PressableStyle())
                    }
                    HStack(spacing: 10) {
                        if let detail = item.detailURL {
                            Link(destination: detail) {
                                Label("打开详情页", systemImage: "arrow.up.right")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(WoolTheme.gradient)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(Capsule().fill(WoolTheme.orange.opacity(0.12)))
                                    .overlay(Capsule().stroke(WoolTheme.orange.opacity(0.22), lineWidth: 1))
                            }
                            .buttonStyle(PressableStyle())
                        }
                        Button {
                            UIPasteboard.general.string = item.title
                            copied = true
                            Task {
                                try? await Task.sleep(nanoseconds: 1_500_000_000)
                                copied = false
                            }
                        } label: {
                            Label(copied ? "已复制" : "复制活动名", systemImage: "doc.on.doc.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(WoolTheme.gradient)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(WoolTheme.orange.opacity(0.12)))
                                .overlay(Capsule().stroke(WoolTheme.orange.opacity(0.22), lineWidth: 1))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }

                Text("活动规则、名额和截止时间以官方规则为准，参加前先看官方入口确认。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
            .padding(.horizontal, 12)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("活动详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    fav.toggle()
                    onToggleFav()
                } label: {
                    Image(systemName: fav ? "star.fill" : "star")
                        .foregroundColor(WoolTheme.orange)
                }
            }
        }
        .onAppear { fav = isFav }
        .task {
            // 转场完成后再标已读，避免点击瞬间改列表状态打断 push
            try? await Task.sleep(nanoseconds: 600_000_000)
            onRead()
        }
    }

    private var validityText: String {
        let deadline = AssistantDate.deadlineText(validTo: item.validTo,
                                                  validToDays: item.validToDays,
                                                  today: AssistantDate.todayDays())
        switch (item.validFrom.isEmpty, item.validTo.isEmpty) {
        case (false, false):
            return deadline.isEmpty ? "\(item.validFrom) 至 \(item.validTo)"
                : "\(item.validFrom) 至 \(item.validTo)（\(deadline)）"
        case (true, false):
            return deadline.isEmpty ? "至 \(item.validTo)" : "至 \(item.validTo)（\(deadline)）"
        case (false, true):
            return "\(item.validFrom) 起"
        case (true, true):
            return ""
        }
    }

    private var steps: [String] {
        item.participation
            .components(separatedBy: "→")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        Group {
            if !value.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    Text(label)
                        .font(.subheadline.bold())
                        .foregroundColor(.secondary)
                        .frame(width: 52, alignment: .leading)
                    Text(value)
                        .font(.subheadline)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private func keyTag(_ text: String, _ color: Color, big: Bool = false) -> some View {
        Text(text)
            .font(big ? .system(size: 14, weight: .bold) : .caption.bold())
            .foregroundColor(color)
            .padding(.horizontal, big ? 10 : 8)
            .padding(.vertical, big ? 5 : 4)
            .background(Capsule().fill(color.opacity(0.12)))
            .overlay(Capsule().stroke(color.opacity(0.2), lineWidth: 1))
            .lineLimit(1)
    }

    private func sectionTitle(_ text: String) -> some View {
        HStack(spacing: 7) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(WoolTheme.gradient)
                .frame(width: 4, height: 17)
            Text(text).font(.headline)
        }
    }
}

enum ThreadParser {
    private static var regexCache: [String: NSRegularExpression] = [:]
    private static let regexLock = NSLock()
    private static func cachedRegex(_ pattern: String) -> NSRegularExpression? {
        regexLock.lock(); defer { regexLock.unlock() }
        if let hit = regexCache[pattern] { return hit }
        guard let r = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        if regexCache.count > 40 { regexCache.removeAll() }
        regexCache[pattern] = r
        return r
    }
    static func parse(html raw: String) -> ThreadDetail {
        var detail = ThreadDetail()
        var html = raw
        html = html.replacingOccurrences(of: "<script[\\s\\S]*?</script>", with: " ", options: .regularExpression)
        html = html.replacingOccurrences(of: "<style[\\s\\S]*?</style>", with: " ", options: .regularExpression)
        if html.contains("主题正在审核") || html.contains("主题审核中") {
            detail.text = "帖子审核中，正文暂时看不到，点打开原帖查看。"
            detail.comments = []
            return detail
        }
        let blocks = extractBlocks(html)
        guard var body = blocks.first else {
            detail.text = "正文解析不到，点打开原帖查看。"
            detail.comments = []
            return detail
        }
        let authors = extract(
            pattern: "href=\"home\\.php\\?mod=space&uid=\\d+[^\"]*\"[^>]*>([^<]{1,30})<",
            in: html).map { $0.trimmingCharacters(in: .whitespaces) }
        detail.author = authors.first.flatMap { $0.isEmpty ? nil : $0 }

        // 砍掉「更多帖子推荐」之后的一切
        if let r = body.range(of: "更多帖子推荐") {
            body = String(body[..<r.lowerBound])
        }
        // 活动链接：href + 正文纯文本链接（短信里贴的 https://…）+ 裸域名
        let bodyText = plainText(body)
        detail.links = extract(pattern: "href=\"(https?://[^\"]+)\"", in: body)
            .filter { isActivityLink($0) }
        detail.links += textLinks(bodyText)
        detail.images = extract(pattern: "<img[^>]+src=\"([^\"]+)\"", in: body)
            .map { $0.hasPrefix("//") ? "https:" + $0 : $0 }
            .filter { $0.hasPrefix("http") && !$0.contains("avatar") && !$0.contains("logo")
                && !$0.contains("emoji") && !$0.contains("smiley") && !$0.contains("emotion")
                && !$0.contains("face_") && !$0.contains("/public/") }
        detail.text = String(bodyText.prefix(600))
        if detail.text.isEmpty {
            detail.text = detail.images.isEmpty
                ? "楼主没写文字，点打开原帖查看。"
                : "楼主只发了图片，看下面图片/二维码。"
        }
        // 完整评论列表（楼层顺序）+ 评论重点标记；总数取「全部评论 N」
        if let totalText = extract(pattern: "全部评论<span[^>]*>(\\d+)</span>", in: html).first,
           let total = Int(totalText) {
            detail.commentTotal = total
        }
        var comments: [(author: String, text: String, links: [String])] = []
        var fullComments: [PostComment] = []
        for i in 1..<blocks.count {
            let name = i < authors.count ? authors[i] : "网友"
            // 去掉引用块，只留评论人自己的话（多行保留）
            let ownBlock = blocks[i].replacingOccurrences(
                of: "<blockquote[\\s\\S]*?</blockquote>", with: " ",
                options: .regularExpression)
            let cText = plainText(ownBlock)
            var cLinks = extract(pattern: "href=\"(https?://[^\"]+)\"", in: blocks[i])
                .filter { isActivityLink($0) }
            cLinks += textLinks(cText)
            cLinks = Array(NSOrderedSet(array: cLinks)) as? [String] ?? cLinks
            comments.append((name, cText, cLinks))
            // 评论里的链接也进活动链接区，一键复制
            detail.links += cLinks
            var display = String(cText.prefix(500))
            let extraLinks = cLinks.filter { !display.contains($0) }
            if !extraLinks.isEmpty {
                display += (display.isEmpty ? "" : "\n") + extraLinks.joined(separator: "\n")
            }
            fullComments.append(PostComment(
                author: name, text: display,
                category: HighlightExtractor.classifyComment(text: cText, links: cLinks)))
        }
        detail.comments = fullComments
        detail.commentCount = detail.commentTotal ?? comments.count
        detail.commentKeys = HighlightExtractor.commentKeys(comments)
        detail.links = Array((Array(NSOrderedSet(array: detail.links)) as? [String] ?? detail.links).prefix(20))
        detail.images = Array(NSOrderedSet(array: detail.images)) as? [String] ?? detail.images
        return detail
    }

    /// 活动链接过滤：排除原帖/卡农站内/图片/静态资源
    static func isActivityLink(_ u: String) -> Bool {
        let low = u.lowercased()
        guard low.hasPrefix("http://") || low.hasPrefix("https://") else { return false }
        if low.contains("kanong") || low.contains("allorigins") { return false }
        let path = low.split(separator: "?").first.map(String.init) ?? low
        for ext in [".jpg", ".jpeg", ".png", ".gif", ".webp", ".bmp", ".css", ".js", ".ico"] {
            if path.hasSuffix(ext) { return false }
        }
        if low.contains("avatar") || low.contains("/logo") { return false }
        return true
    }

    /// 从纯文本提取链接：小程序口令 + 完整 https://…（含短信里贴的）+ 裸域名入口（如 hccb.cn/26n）
    static func textLinks(_ text: String) -> [String] {
        var out: [String] = []
        var rest = text
        // 小程序口令 #小程序://名称/代码，完整保留，复制后粘贴到微信打开
        for m in extract(pattern: "(#小程序[:：]//[^/\\s，。；、）】]{1,30}/[A-Za-z0-9_-]+)", in: text) {
            out.append(m.replacingOccurrences(of: "#小程序：//", with: "#小程序://"))
            rest = rest.replacingOccurrences(of: m, with: " ")
        }
        for u in extract(pattern: "(https?://[A-Za-z0-9\\-._~:/?#@!$&()*+,;=%]+)", in: text) {
            let clean = u.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)]}\u{3002}\u{ff0c}"))
            if isActivityLink(clean) { out.append(clean) }
            rest = rest.replacingOccurrences(of: u, with: " ")
        }
        for d in extract(pattern: "(?<![\\w./-])((?:[a-z0-9-]+\\.)+(?:cn|com|net|top|xyz|cc|me|io)(?:/[A-Za-z0-9\\-._~:/?#@!$&()*+,;=%]*)?)",
                         in: rest) {
            let clean = "https://" + d.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)]}\u{3002}\u{ff0c}"))
            if isActivityLink(clean) { out.append(clean) }
        }
        return Array(NSOrderedSet(array: out)) as? [String] ?? out
    }

    /// 所有楼层正文 div（comiis_messages），按 div 嵌套配平；兜底 Discuz t_f。
    private static func extractBlocks(_ html: String) -> [String] {
        let ns = html as NSString
        var out: [String] = []
        guard let openRegex = cachedRegex(
            "<div\\b[^>]*class\\s*=\\s*[\"''][^\"'']*comiis_messages[^\"'']*[\"''][^>]*>"),
              let tagRegex = cachedRegex("<div\\b[^>]*>|</div>") else { return out }
        for open in openRegex.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
            let start = open.range.location + open.range.length
            var depth = 1
            var end = ns.length
            for t in tagRegex.matches(in: html, range: NSRange(location: start, length: ns.length - start)) {
                if ns.substring(with: t.range).hasPrefix("</") { depth -= 1 } else { depth += 1 }
                if depth == 0 { end = t.range.location; break }
            }
            out.append(ns.substring(with: NSRange(location: start, length: end - start)))
        }
        if out.isEmpty,
           let tfRegex = cachedRegex(
            "<td\\b[^>]*class\\s*=\\s*[\"''][^\"'']*\\bt_f\\b[^\"'']*[\"''][^>]*>([\\s\\S]*?)</td>"),
           let m = tfRegex.firstMatch(in: html, range: NSRange(location: 0, length: ns.length)),
           m.numberOfRanges > 1 {
            out.append(ns.substring(with: m.range(at: 1)))
        }
        return out
    }

    private static func extract(pattern: String, in text: String) -> [String] {
        guard let regex = cachedRegex(pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { m in
            guard m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: text) else { return nil }
            return String(text[r]).replacingOccurrences(of: "&amp;", with: "&")
        }
    }

    private static func plainText(_ html: String) -> String {
        var s = html
        s = s.replacingOccurrences(of: "<script[\\s\\S]*?</script>", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "<style[\\s\\S]*?</style>", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "<br[^>]*>", with: "\n", options: .regularExpression)
        s = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
        // 图标字体实体 &#xe655; 这类直接去掉
        s = s.replacingOccurrences(of: "&#[xX][0-9a-fA-F]+;", with: "", options: .regularExpression)
        s = String(s.unicodeScalars.filter { !(0xE000...0xF8FF).contains($0.value) })
        let noise: Set<String> = ["导航", "发帖", "菜单", "请登录", "数据加载中", "说点什么吧...", "说点什么吧", "全部评论", "复制链接", "举报", "更多帖子推荐"]
        let lines = s.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !noise.contains($0) }
        return lines.joined(separator: "\n").prefix(2000).description
    }
}

enum QRDecoder {
    static func decode(imageURLs: [String]) async -> [String] {
        var found: [String] = []
        for s in imageURLs {
            guard let url = URL(string: s) else { continue }
            var req = URLRequest(url: url)
            req.timeoutInterval = 8
            guard let (data, _) = try? await WoolNet.session.data(for: req),
                  let image = ImageDownsample.decode(data, maxPixel: 900),
                  let cg = image.cgImage else { continue }
            let results = await Task.detached(priority: .utility) { () -> [String] in
                let request = VNDetectBarcodesRequest()
                request.symbologies = [.qr]
                let handler = VNImageRequestHandler(cgImage: cg, options: [:])
                try? handler.perform([request])
                return (request.results ?? []).compactMap { $0.payloadStringValue }
            }.value
            for r in results where !found.contains(r) {
                found.append(r)
            }
        }
        return found
    }
}


/// 降采样解码：只解到需要的尺寸，不占原图内存（容器里防被系统杀）
enum ImageDownsample {
    static func decode(_ data: Data, maxPixel: CGFloat) -> UIImage? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
        else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// 帖子图片：限宽限高按比例，小图不放大，小图标直接不显示
struct PostImageView: View {
    let url: URL
    @State private var image: UIImage?
    @State private var failed = false
    @State private var showFull = false
    @State private var reloadToken = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let image {
                if image.size.width >= 60 && image.size.height >= 60 {
                    let scale = min(1, 260 / max(image.size.height, 1),
                                    (UIScreen.main.bounds.width - 64) / max(image.size.width, 1))
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: image.size.width * scale,
                               height: image.size.height * scale)
                        .cornerRadius(10)
                        .frame(maxWidth: .infinity)
                        .onTapGesture { showFull = true }
                        .fullScreenCover(isPresented: $showFull) {
                            FullImageView(url: url, preview: image)
                        }
                }
            } else if failed {
                Text("图片加载失败")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .task(id: reloadToken) {
            guard image == nil else { return }
            var req = URLRequest(url: url)
            req.timeoutInterval = 10
            if let (data, _) = try? await WoolNet.session.data(for: req),
               let img = ImageDownsample.decode(data, maxPixel: 600) {
                image = img
            } else if !Task.isCancelled {
                failed = true
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                image = nil  // 切后台释放图片内存，回前台自动重拉显示
            } else if phase == .active, image == nil {
                failed = false
                reloadToken += 1
            }
        }
    }
}


/// 全屏看大图：双指缩放、拖动、保存到相册
struct FullImageView: View {
    let url: URL
    let preview: UIImage
    @State private var full: UIImage?
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var saveMsg: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
                .onTapGesture {
                    if scale <= 1 { full = nil; dismiss() }
                }
            Image(uiImage: full ?? preview)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { v in scale = min(max(lastScale * v, 1), 6) }
                        .onEnded { _ in lastScale = scale }
                )
                .simultaneousGesture(
                    DragGesture()
                        .onChanged { v in
                            offset = CGSize(width: lastOffset.width + v.translation.width,
                                            height: lastOffset.height + v.translation.height)
                        }
                        .onEnded { _ in lastOffset = offset }
                )
                .onTapGesture(count: 2) {
                    withAnimation {
                        scale = scale > 1 ? 1 : 2.5
                        lastScale = scale
                        offset = .zero; lastOffset = .zero
                    }
                }
                .onTapGesture {
                    // 单击关闭；放大状态下先还原，不误关
                    if scale > 1 {
                        withAnimation {
                            scale = 1; lastScale = 1
                            offset = .zero; lastOffset = .zero
                        }
                    } else {
                        full = nil; dismiss()
                    }
                }
            VStack {
                HStack {
                    Button { full = nil; dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Circle().fill(Color.white.opacity(0.18)))
                    }
                    Spacer()
                    Button { save() } label: {
                        Label("保存到相册", systemImage: "square.and.arrow.down")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .background(Capsule().fill(WoolTheme.gradient))
                    }
                }
                .padding()
                Spacer()
                if let saveMsg {
                    Text(saveMsg)
                        .font(.footnote).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.2)))
                        .padding(.bottom, 30)
                }
            }
        }
        .task { await loadFull() }
        .onDisappear { full = nil }
        .onChange(of: scenePhase) { phase in
            if phase == .background { full = nil }
        }
    }

    // 进大图才加载高清（上限1600），退出/切后台释放
    private func loadFull() async {
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        if let (data, _) = try? await WoolNet.session.data(for: req) {
            full = ImageDownsample.decode(data, maxPixel: 1600)
        }
    }

    private func save() {
        PhotoSaver.shared.save(full ?? preview) { ok in
            saveMsg = ok ? "已保存到相册" : "保存失败，去设置里允许相册权限"
        }
    }
}

final class PhotoSaver: NSObject {
    static let shared = PhotoSaver()
    private var done: ((Bool) -> Void)?
    func save(_ image: UIImage, completion: @escaping (Bool) -> Void) {
        done = completion
        UIImageWriteToSavedPhotosAlbum(image, self,
            #selector(saved(_:didFinishSavingWithError:contextInfo:)), nil)
    }
    @objc private func saved(_ image: UIImage,
                             didFinishSavingWithError error: Error?,
                             contextInfo: UnsafeMutableRawPointer?) {
        done?(error == nil)
        done = nil
    }
}
