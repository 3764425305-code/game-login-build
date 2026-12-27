import SwiftUI
import UIKit

// 独立测试页：粘贴 Stream 复制的 myorder 整条 cURL，请求后显示原始返回。
// 只显示返回 JSON 和字段名清单，不做金额汇总。cURL 只存本机 UserDefaults。
struct ContentView: View {
    @AppStorage("myorderCurl") private var curlText: String = ""
    @State private var status: String = "还没测。把 Stream 复制的整条 cURL 粘到上面，点测试。"
    @State private var fieldList: String = ""
    @State private var resultJSON: String = ""
    @State private var testing = false
    @State private var copied = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("粘贴整条 cURL（Stream 里复制的那条 myorder 请求）")
                        .font(.subheadline).foregroundStyle(.secondary)
                    TextEditor(text: $curlText)
                        .font(.system(.caption, design: .monospaced))
                        .frame(height: 120)
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.4)))
                    HStack(spacing: 10) {
                        Button {
                            if let s = UIPasteboard.general.string { curlText = s }
                        } label: { Label("粘贴", systemImage: "doc.on.clipboard") }
                            .buttonStyle(.bordered)
                        Button(role: .destructive) {
                            curlText = ""; status = "已清除。"; fieldList = ""; resultJSON = ""
                        } label: { Label("清除", systemImage: "trash") }
                            .buttonStyle(.bordered)
                        Spacer()
                        Button {
                            Task { await runTest() }
                        } label: {
                            if testing { ProgressView() }
                            Label(testing ? "测试中" : "测试", systemImage: "play.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(testing || curlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    Text(status).font(.subheadline)
                    if !fieldList.isEmpty {
                        HStack {
                            Text("字段名清单").font(.headline)
                            Spacer()
                            Button("复制字段清单") {
                                UIPasteboard.general.string = fieldList; copied = "字段清单已复制"
                            }.font(.subheadline)
                        }
                        Text(fieldList)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(8)
                    }
                    if !resultJSON.isEmpty {
                        HStack {
                            Text("返回 JSON").font(.headline)
                            Spacer()
                            Button("复制 JSON") {
                                UIPasteboard.general.string = resultJSON; copied = "JSON 已复制"
                            }.font(.subheadline)
                        }
                        Text(resultJSON)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(8)
                    }
                    if !copied.isEmpty {
                        Text(copied).font(.caption).foregroundStyle(.secondary)
                    }
                    Text("说明：cURL 只存在这台手机里，不上传。结果区只显示接口返回，不显示你的 key。截图发回字段清单和 JSON 就能核对字段。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("领取记录测试")
        }
    }

    @MainActor
    private func runTest() async {
        testing = true
        copied = ""
        defer { testing = false }
        guard let request = CurlParser.parse(curlText) else {
            status = "解析失败：没在粘贴内容里找到 http 地址。确认复制的是整条 cURL。"
            return
        }
        status = "请求中…"
        do {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 30
            let session = URLSession(configuration: config)
            let (data, response) = try await session.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            // URLSession 自动解 gzip，这里拿到的是明文
            if let obj = try? JSONSerialization.jsonObject(with: data) {
                let pretty = (try? JSONSerialization.data(
                    withJSONObject: obj,
                    options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]))
                    .flatMap { String(data: $0, encoding: .utf8) } ?? ""
                resultJSON = pretty
                var fields: [String] = []
                collectFields(obj, path: "", into: &fields)
                fieldList = Array(NSOrderedSet(array: fields)).compactMap { $0 as? String }
                    .joined(separator: "\n")
                status = "HTTP \(code)，返回 \(data.count) 字节，JSON 解析成功。字段清单在下面，截图发回。"
            } else {
                resultJSON = String(data: data, encoding: .utf8)
                    ?? "（返回不是文字，共 \(data.count) 字节）"
                fieldList = ""
                status = "HTTP \(code)，返回 \(data.count) 字节，但不是 JSON。原文在下面，截图发回。"
            }
        } catch {
            status = "请求失败：\(error.localizedDescription)。key 可能过期了，重新在微信里打开领取记录页、Stream 重抓一条再粘。"
        }
    }

    private func collectFields(_ value: Any, path: String, into out: inout [String]) {
        switch value {
        case let dict as [String: Any]:
            if dict.isEmpty { out.append("\(path.isEmpty ? "(根)" : path): 空对象"); return }
            for key in dict.keys.sorted() {
                let p = path.isEmpty ? key : "\(path).\(key)"
                collectFields(dict[key]!, path: p, into: &out)
            }
        case let arr as [Any]:
            out.append("\(path): 数组[\(arr.count)条]")
            if let first = arr.first {
                collectFields(first, path: path + "[]", into: &out)
            }
        case is String: out.append("\(path): 字符串")
        case is NSNumber: out.append("\(path): 数字")
        case is NSNull: out.append("\(path): null")
        default: out.append("\(path): 其他")
        }
    }
}

// 最小 cURL 解析：地址、-H 头、-b/--cookie、-X 方法、--data/-d 请求体
enum CurlParser {
    static func parse(_ text: String) -> URLRequest? {
        let tokens = tokenize(text)
        var urlString: String?
        var headers: [(String, String)] = []
        var method: String?
        var body: String?
        var i = 0
        while i < tokens.count {
            let t = tokens[i]
            switch t {
            case "-H", "--header":
                if i + 1 < tokens.count, let idx = tokens[i + 1].firstIndex(of: ":") {
                    let name = String(tokens[i + 1][..<idx]).trimmingCharacters(in: .whitespaces)
                    let value = String(tokens[i + 1][tokens[i + 1].index(after: idx)...])
                        .trimmingCharacters(in: .whitespaces)
                    headers.append((name, value))
                    i += 1
                }
            case "-b", "--cookie":
                if i + 1 < tokens.count { headers.append(("Cookie", tokens[i + 1])); i += 1 }
            case "-X", "--request":
                if i + 1 < tokens.count { method = tokens[i + 1]; i += 1 }
            case "-d", "--data", "--data-raw", "--data-binary", "--data-ascii":
                if i + 1 < tokens.count { body = tokens[i + 1]; i += 1 }
            case "--url":
                if i + 1 < tokens.count { urlString = tokens[i + 1]; i += 1 }
            default:
                if urlString == nil, t.hasPrefix("http://") || t.hasPrefix("https://") {
                    urlString = t
                }
            }
            i += 1
        }
        guard let urlString, let url = URL(string: urlString) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = method ?? (body == nil ? "GET" : "POST")
        for (name, value) in headers {
            // Host/Content-Length/Accept-Encoding 交给系统，避免 gzip 头对不上
            if ["host", "content-length", "accept-encoding"].contains(name.lowercased()) { continue }
            request.setValue(value, forHTTPHeaderField: name)
        }
        if let body { request.httpBody = Data(body.utf8) }
        return request
    }

    // 按 shell 规则切词：单/双引号内不拆，反斜杠续行去掉
    static func tokenize(_ text: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var quote: Character?
        var escaped = false
        for ch in text {
            if escaped {
                if ch != "\n" { current.append(ch) }
                escaped = false
                continue
            }
            if ch == "\\", quote != "'" { escaped = true; continue }
            if let q = quote {
                if ch == q { quote = nil } else { current.append(ch) }
                continue
            }
            if ch == "'" || ch == "\"" { quote = ch; continue }
            if ch.isWhitespace {
                if !current.isEmpty { tokens.append(current); current = "" }
                continue
            }
            current.append(ch)
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }
}
