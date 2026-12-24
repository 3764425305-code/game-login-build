import SwiftUI
import UIKit
struct ContentView: View {
    @State private var msg = "点下面按钮开始测试"
    var body: some View {
        VStack(spacing: 24) {
            Text("微信扫码测试").font(.title.bold())
            Text(msg).multilineTextAlignment(.center)
            Button("开始扫码") {
                let vc = DualAuthViewController()
                vc.modalPresentationStyle = .fullScreen
                vc.onFinished = { msg = "完成：游戏ck和信用分都抓到了" }
                UIApplication.shared.connectedScenes
                    .compactMap { ($0 as? UIWindowScene)?.keyWindow }
                    .first?.rootViewController?.present(vc, animated: true)
            }
            .font(.headline).padding(.horizontal, 32).padding(.vertical, 14)
            .background(Color.green).foregroundColor(.white).cornerRadius(14)
        }.padding()
    }
}
