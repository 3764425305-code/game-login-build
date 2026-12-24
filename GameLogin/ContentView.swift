import SwiftUI
import UIKit
struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Text("微信双CK测试").font(.title.bold())
            Button("信用分扫码") { present(CreditAuthViewController()) }
            Button("游戏手填ck") { present(GameCKInputViewController()) }
        }.font(.headline).padding()
    }
    func present(_ vc: UIViewController) {
        vc.modalPresentationStyle = .fullScreen
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController?.present(vc, animated: true)
    }
}
