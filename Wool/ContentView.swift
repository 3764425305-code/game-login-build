import SwiftUI
import UserNotifications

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

@MainActor
final class WoolStore: ObservableObject {
    @Published var items: [WoolItem] = []
    @Published var newTids: Set<String> = []
    @Published var loading = false
    @Published var errorText: String?
    @Published var lastUpdated: Date?
    @Published var linkCount = 0
    @Published var qrCount = 0
    @Published var highlights: [String: WoolHighlight] = [:]
    @Published var timeTexts: [String: String] = [:]
    @Published var authors: [String: String] = [:]

    private func precompute(_ list: [WoolItem]) {
        linkCount = list.filter(\.hasLink).count
        qrCount = list.filter(\.hasQr).count
        var hl: [String: WoolHighlight] = [:]; var tt: [String: String] = [:]; var au: [String: String] = [:]
        for it in list {
            hl[it.tid] = HighlightExtractor.extract(title: it.title)
            tt[it.tid] = WoolDate.text(it.date)
            if let a = UserDefaults.standard.string(forKey: "author_\(it.tid)") { au[it.tid] = a }
        }
        highlights = hl; timeTexts = tt; authors = au
    }

    private let listURL = URL(string: "https://app.kiko.loc.cc:8443/api/kanong/pushed")!
    private let seenKey = "seenTids"
    private let cacheKey = "cachedItems"

    init() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode([WoolItem].self, from: data) {
            items = cached
            precompute(cached)
        }
    }

    private var lastRefreshAt: Date?
    func refresh(notifyEnabled: Bool) async {
        if loading { return }
        if let last = lastRefreshAt, Date().timeIntervalSince(last) < 20, !items.isEmpty { return }
        loading = true
        defer { loading = false }
        do {
            var req = URLRequest(url: listURL)
            req.timeoutInterval = 20
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode(PushedResponse.self, from: data)
            let seen = Set(UserDefaults.standard.stringArray(forKey: seenKey) ?? [])
            let fresh = decoded.items.filter { !seen.contains($0.tid) }
            if !seen.isEmpty {
                newTids.formUnion(fresh.map(\.tid))
                if notifyEnabled && !fresh.isEmpty {
                    Self.notify(fresh)
                }
            }
            lastRefreshAt = Date()
            if decoded.items.map(\.tid) != items.map(\.tid) || items.isEmpty {
                var tx = Transaction(); tx.disablesAnimations = true
                withTransaction(tx) {
                    items = decoded.items
                    precompute(decoded.items)
                }
            }
            errorText = nil
            lastUpdated = Date()
            DetailCache.prefetch(decoded.items.map(\.tid))
            UserDefaults.standard.set(decoded.items.map(\.tid), forKey: seenKey)
            if let cache = try? JSONEncoder().encode(decoded.items) {
                UserDefaults.standard.set(cache, forKey: cacheKey)
            }
        } catch {
            errorText = "拉不到羊毛列表，检查网络后下拉重试"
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
}

enum WoolFilter: String, CaseIterable {
    case all = "全部"
    case link = "有链接"
    case qr = "有二维码"
    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .link: return "link"
        case .qr: return "qrcode"
        }
    }
}

/// 全 App 统一视觉：橙→粉渐变（与 App 图标一致）
enum WoolTheme {
    static let orange = Color(red: 1.0, green: 0.54, blue: 0.0)
    static let pink = Color(red: 1.0, green: 0.18, blue: 0.47)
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
    @State private var filter: WoolFilter = .all
    @State private var search = ""
    @State private var showSettings = false
    @Namespace private var filterNS
    @Environment(\.scenePhase) private var scenePhase

    private var shown: [WoolItem] {
        store.items.filter { item in
            switch filter {
            case .all: break
            case .link: if !item.hasLink { return false }
            case .qr: if !item.hasQr { return false }
            }
            if !search.isEmpty && !item.title.localizedCaseInsensitiveContains(search) {
                return false
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                if let errorText = store.errorText, store.items.isEmpty {
                    headerCard
                    filterBar
                    Spacer()
                    Text(errorText).foregroundColor(.secondary)
                    Button {
                        Task { await store.refresh(notifyEnabled: notifyEnabled) }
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
                    headerCard
                    filterBar
                    Spacer()
                    Text(store.items.isEmpty ? "正在拉羊毛…" : "没有符合的羊毛")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List {
                        headerCard
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowBackground(Color.clear)
                        filterBar
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowBackground(Color.clear)
                        ForEach(shown) { item in
                            NavigationLink(value: item) {
                                row(item)
                            }
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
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
                    .refreshable { await store.refresh(notifyEnabled: notifyEnabled) }
                }
            }
            .navigationTitle("羊毛监控")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: WoolItem.self) { item in
                DetailView(item: item)
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜标题，比如农行")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await store.refresh(notifyEnabled: notifyEnabled) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(WoolTheme.gradient)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                            .overlay(Circle().stroke(Color.primary.opacity(0.06), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(WoolTheme.gradient)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                            .overlay(Circle().stroke(Color.primary.opacity(0.06), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .sheet(isPresented: $showSettings) {
                settingsSheet
            }
            .task { await store.refresh(notifyEnabled: notifyEnabled) }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    Task { await store.refresh(notifyEnabled: notifyEnabled) }
                }
            }
        }
    }

    private var headerCard: some View {
        let linkCount = store.linkCount
        let qrCount = store.qrCount
        return HStack(spacing: 10) {
            Text("羊")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(WoolTheme.gradient)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white))
            VStack(alignment: .leading, spacing: 0) {
                Text("今日羊毛 \(store.items.count) 条")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(store.items.isEmpty ? "正在拉取…" : "最新 \(WoolDate.text(store.items.first?.date))")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.85))
            }
            Spacer()
            headerChip(icon: "link", text: "\(linkCount)")
            headerChip(icon: "qrcode", text: "\(qrCount)")
            ProgressView().tint(.white).controlSize(.small).frame(width: 18, height: 18).opacity(store.loading ? 1 : 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(WoolTheme.gradient))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func headerChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold))
            Text(text).font(.caption.bold())
        }
        .foregroundColor(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(Color.white.opacity(0.22)))
        .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
    }

    private var filterBar: some View {
        HStack(spacing: 4) {
            ForEach(WoolFilter.allCases, id: \.self) { f in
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
                .buttonStyle(PressableStyle())
            }
        }
        .padding(4)
        .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
        .overlay(Capsule().stroke(Color.primary.opacity(0.05), lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func row(_ item: WoolItem) -> some View {
        let hl = store.highlights[item.tid] ?? WoolHighlight(platform: nil, amount: nil, type: nil, cleanTitle: item.title)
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
                                .foregroundColor(WoolTheme.pink)
                        }
                        if let platform = hl.platform { tag(platform, icon: "building.2", WoolTheme.orange) }
                        if let type = hl.type { tag(type, icon: "ticket", WoolTheme.pink) }
                    }
                }
                Text(hl.cleanTitle.isEmpty ? "（无标题）" : hl.cleanTitle)
                    .font(.system(size: 16, weight: .semibold))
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
                        Text(store.timeTexts[item.tid] ?? "")
                    }
                    if item.hasLink { tag("有链接", icon: "link", WoolTheme.orange) }
                    if item.hasQr { tag("有二维码", icon: "qrcode", WoolTheme.pink) }
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground)))
    }

    private func tag(_ text: String, icon: String, _ color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(text)
        }
        .font(.caption2.bold())
        .foregroundColor(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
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
                Section("数据") {
                    HStack {
                        Text("已拉到")
                        Spacer()
                        Text("\(store.items.count) 条").foregroundColor(.secondary)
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
                    Text("羊毛监控 1.3 · 数据来自卡农已推送列表")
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
            .onAppear { if notifyEnabled { requestNotifyPermission() } }
        }
        .presentationDetents([.medium, .large])
    }

    private func requestNotifyPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
}
