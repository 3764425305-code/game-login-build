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

    private let listURL = URL(string: "https://app.kiko.loc.cc:8443/api/kanong/pushed")!
    private let seenKey = "seenTids"
    private let cacheKey = "cachedItems"

    init() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode([WoolItem].self, from: data) {
            items = cached
        }
    }

    func refresh(notifyEnabled: Bool) async {
        if loading { return }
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
            items = decoded.items
            errorText = nil
            lastUpdated = Date()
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
}

struct ContentView: View {
    @StateObject private var store = WoolStore()
    @AppStorage("notifyEnabled") private var notifyEnabled = true
    @State private var filter: WoolFilter = .all
    @State private var search = ""
    @State private var showSettings = false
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
                headerCard
                Picker("筛选", selection: $filter) {
                    ForEach(WoolFilter.allCases, id: \.self) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                if let errorText = store.errorText, store.items.isEmpty {
                    Spacer()
                    Text(errorText).foregroundColor(.secondary)
                    Button("重试") { Task { await store.refresh(notifyEnabled: notifyEnabled) } }
                        .padding(.top, 8)
                    Spacer()
                } else if shown.isEmpty && !store.loading {
                    Spacer()
                    Text(store.items.isEmpty ? "正在拉羊毛…" : "没有符合的羊毛")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List(shown) { item in
                        NavigationLink(value: item) {
                            row(item)
                        }
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                        .listRowBackground(Color.clear)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color(.systemGroupedBackground))
                    .refreshable { await store.refresh(notifyEnabled: notifyEnabled) }
                }
            }
            .navigationTitle("羊毛监控")
            .navigationDestination(for: WoolItem.self) { item in
                DetailView(item: item)
            }
            .searchable(text: $search, prompt: "搜标题，比如农行")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await store.refresh(notifyEnabled: notifyEnabled) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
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
        HStack(spacing: 12) {
            Text("羊")
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(width: 46, height: 46)
                .background(
                    LinearGradient(colors: [.orange, .pink],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                .cornerRadius(13)
            VStack(alignment: .leading, spacing: 2) {
                Text("今日羊毛")
                    .font(.headline)
                Text(store.items.isEmpty ? "正在拉取…" :
                        "共 \(store.items.count) 条 · 最新 \(WoolDate.text(store.items.first?.date))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if store.loading { ProgressView() }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private func row(_ item: WoolItem) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 6) {
                if store.newTids.contains(item.tid) {
                    Text("新")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .cornerRadius(4)
                }
                Text(item.title)
                    .font(.body)
                    .lineLimit(2)
            }
            HStack(spacing: 8) {
                Text(WoolDate.text(item.date))
                if item.hasLink { tag("有链接", .blue) }
                if item.hasQr { tag("有二维码", .purple) }
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.05), lineWidth: 1))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    private func tag(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .cornerRadius(4)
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
                    Text("羊毛监控 1.0 · 数据来自卡农已推送列表")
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
