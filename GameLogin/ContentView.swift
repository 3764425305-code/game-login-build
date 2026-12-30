import SwiftUI
import PhotosUI
import UIKit
import ImageIO
import Security
import UniformTypeIdentifiers
import Vision
import WebKit
import UserNotifications

// MARK: - 设计令牌（design-toolkit：间距/圆角/字号成体系，不随手编；
// apple-design：系统字号层级、SF Symbols、spring 动画、haptics 反馈）


// MARK: - 主题颜色（「我的」页面选，整个 App 按钮/胶囊/开关跟着变，存本机）
// 橙红提醒、绿已满足回归、红封禁/信用分不足/限制所有社交不跟主题变，永远是原色。
enum AppTheme: String, CaseIterable, Identifiable {
    case system, black, strawberry, sky, creamOrange, mint, grape, lemon, peach, deepSea, blackGold
    case sakura, kleinBlue, matcha, taro, caramel, mistBlue, wineRed, silverGray
    // 渐变主题（电影级：上浅下深、多色过渡）
    case californiaHaze, parisDawn, seoulAfterglow, hongKong1962, arrakisGold, auroraNight
    var id: String { rawValue }
    var name: String {
        switch self {
        case .system: return "系统"
        case .black: return "黑色"
        case .strawberry: return "草莓粉"
        case .sky: return "天空蓝"
        case .creamOrange: return "奶油橙"
        case .mint: return "薄荷绿"
        case .grape: return "葡萄紫"
        case .lemon: return "柠檬黄"
        case .peach: return "桃子粉"
        case .deepSea: return "深海蓝"
        case .blackGold: return "黑金"
        case .sakura: return "樱花粉"
        case .kleinBlue: return "克莱因蓝"
        case .matcha: return "抹茶绿"
        case .taro: return "香芋紫"
        case .caramel: return "焦糖棕"
        case .mistBlue: return "雾霾蓝"
        case .wineRed: return "酒红"
        case .silverGray: return "银灰"
        case .californiaHaze: return "加州晚霞"
        case .parisDawn: return "巴黎清晨"
        case .seoulAfterglow: return "首尔余晖"
        case .hongKong1962: return "香港1962"
        case .arrakisGold: return "沙丘金"
        case .auroraNight: return "极光夜"
        }
    }
    // 系统主题上线时切过去一次；之后用户自己选什么都按本机记录，不再覆盖
    static var current: AppTheme = {
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "wechatGame.theme.systemDefault.v1") {
            defaults.set(true, forKey: "wechatGame.theme.systemDefault.v1")
            defaults.set(AppTheme.system.rawValue, forKey: "wechatGame.theme.v1")
            return .system
        }
        return AppTheme(rawValue: defaults.string(forKey: "wechatGame.theme.v1") ?? "")
            ?? .system
    }()
    // 主按钮底色
    var primary: Color {
        switch self {
        case .system: return Color(red: 0.067, green: 0.067, blue: 0.067) // #111111
        case .black: return Color(red: 0.133, green: 0.133, blue: 0.133) // #222222
        case .strawberry: return Color(red: 1.0, green: 0.420, blue: 0.616) // #FF6B9D
        case .sky: return Color(red: 0.247, green: 0.655, blue: 0.910) // #3FA7E8
        case .creamOrange: return Color(red: 1.0, green: 0.624, blue: 0.180) // #FF9F2E
        case .mint: return Color(red: 0.180, green: 0.800, blue: 0.443) // #2ECC71
        case .grape: return Color(red: 0.545, green: 0.361, blue: 0.965) // #8B5CF6
        case .lemon: return Color(red: 0.961, green: 0.769, blue: 0.0) // #F5C400
        case .peach: return Color(red: 1.0, green: 0.541, blue: 0.357) // #FF8A5B
        case .deepSea: return Color(red: 0.118, green: 0.373, blue: 0.620) // #1E5F9E
        case .blackGold: return Color(red: 0.788, green: 0.635, blue: 0.153) // #C9A227
        case .sakura: return Color(red: 0.949, green: 0.627, blue: 0.745) // #F2A0BE
        case .kleinBlue: return Color(red: 0.0, green: 0.184, blue: 0.655) // #002FA7
        case .matcha: return Color(red: 0.333, green: 0.486, blue: 0.243) // #557C3E
        case .taro: return Color(red: 0.718, green: 0.612, blue: 0.929) // #B79CED
        case .caramel: return Color(red: 0.588, green: 0.361, blue: 0.196) // #965C32
        case .mistBlue: return Color(red: 0.322, green: 0.467, blue: 0.624) // #52779F
        case .wineRed: return Color(red: 0.482, green: 0.118, blue: 0.231) // #7B1E3B
        case .silverGray: return Color(red: 0.420, green: 0.439, blue: 0.471) // #6B7078
        // 渐变主题 primary 取中间色：开关/小胶囊/文字色用
        case .californiaHaze: return Color(red: 0.753, green: 0.290, blue: 0.400) // #C04A66
        case .parisDawn: return Color(red: 0.427, green: 0.353, blue: 0.541) // #6D5A8A
        case .seoulAfterglow: return Color(red: 0.620, green: 0.263, blue: 0.510) // #9E4382
        case .hongKong1962: return Color(red: 0.439, green: 0.243, blue: 0.220) // #703E38
        case .arrakisGold: return Color(red: 0.612, green: 0.400, blue: 0.141) // #9C6624
        case .auroraNight: return Color(red: 0.122, green: 0.478, blue: 0.439) // #1F7A70
        }
    }
    // 渐变主题的双色（上浅下深）；纯色主题 nil
    var gradientColors: [Color]? {
        switch self {
        case .californiaHaze: return [Color(red: 0.910, green: 0.416, blue: 0.290),
                                       Color(red: 0.482, green: 0.176, blue: 0.369)] // 橙→深紫
        case .parisDawn: return [Color(red: 0.788, green: 0.482, blue: 0.541),
                                  Color(red: 0.169, green: 0.227, blue: 0.404)] // 粉灰→深蓝
        case .seoulAfterglow: return [Color(red: 0.898, green: 0.353, blue: 0.541),
                                       Color(red: 0.153, green: 0.208, blue: 0.431)] // 粉→深蓝
        case .hongKong1962: return [Color(red: 0.776, green: 0.227, blue: 0.196),
                                     Color(red: 0.078, green: 0.271, blue: 0.239)] // 红→墨绿
        case .arrakisGold: return [Color(red: 0.788, green: 0.565, blue: 0.180),
                                    Color(red: 0.290, green: 0.180, blue: 0.094)] // 金→深棕
        case .auroraNight: return [Color(red: 0.122, green: 0.639, blue: 0.478),
                                    Color(red: 0.118, green: 0.165, blue: 0.420)] // 极光绿→深蓝
        default: return nil
        }
    }
    // 主题选择圆圈填充：渐变主题渐变色，纯色主题纯色
    var swatch: LinearGradient {
        if self == .system {
            return LinearGradient(colors: [Color.black, Color(red: 0.92, green: 0.92, blue: 0.94)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        return LinearGradient(colors: gradientColors ?? [primary, primary],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    // 主按钮上的字：柠檬黄/黑金/樱花粉/香芋紫底太亮，用深色字才看得清，其余白字
    var onPrimary: Color {
        switch self {
        case .lemon: return Color(red: 0.361, green: 0.290, blue: 0.0)
        case .blackGold: return Color(red: 0.102, green: 0.102, blue: 0.102)
        case .sakura: return Color(red: 0.361, green: 0.141, blue: 0.235)
        case .taro: return Color(red: 0.247, green: 0.165, blue: 0.388)
        default: return Color.white
        }
    }
    // 次按钮浅底（浅色模式）
    var secondaryBackground: Color {
        switch self {
        case .system: return Color(red: 0.914, green: 0.914, blue: 0.933) // #E9E9EE
        case .black: return Color.white // 次按钮白底
        case .strawberry: return Color(red: 1.0, green: 0.933, blue: 0.957) // #FFEEF4
        case .sky: return Color(red: 0.890, green: 0.949, blue: 0.992)
        case .creamOrange: return Color(red: 1.0, green: 0.945, blue: 0.871)
        case .mint: return Color(red: 0.886, green: 0.969, blue: 0.918)
        case .grape: return Color(red: 0.941, green: 0.910, blue: 1.0)
        case .lemon: return Color(red: 1.0, green: 0.965, blue: 0.800)
        case .peach: return Color(red: 1.0, green: 0.914, blue: 0.871)
        case .deepSea: return Color(red: 0.882, green: 0.933, blue: 0.973)
        case .blackGold: return Color(red: 0.961, green: 0.929, blue: 0.824)
        case .sakura: return Color(red: 1.0, green: 0.941, blue: 0.961)
        case .kleinBlue: return Color(red: 0.910, green: 0.933, blue: 1.0)
        case .matcha: return Color(red: 0.937, green: 0.965, blue: 0.910)
        case .taro: return Color(red: 0.953, green: 0.933, blue: 0.988)
        case .caramel: return Color(red: 0.973, green: 0.937, blue: 0.902)
        case .mistBlue: return Color(red: 0.929, green: 0.953, blue: 0.973)
        case .wineRed: return Color(red: 0.976, green: 0.918, blue: 0.941)
        case .silverGray: return Color(red: 0.945, green: 0.949, blue: 0.957)
        case .californiaHaze: return Color(red: 0.988, green: 0.918, blue: 0.910)
        case .parisDawn: return Color(red: 0.941, green: 0.922, blue: 0.961)
        case .seoulAfterglow: return Color(red: 0.976, green: 0.910, blue: 0.941)
        case .hongKong1962: return Color(red: 0.922, green: 0.949, blue: 0.933)
        case .arrakisGold: return Color(red: 0.976, green: 0.941, blue: 0.871)
        case .auroraNight: return Color(red: 0.886, green: 0.961, blue: 0.941)
        }
    }
    // 次按钮深底（深色模式）
    var secondaryBackgroundDark: Color {
        switch self {
        case .system: return Color(red: 0.173, green: 0.173, blue: 0.180) // #2C2C2E
        case .black: return Color(red: 0.173, green: 0.173, blue: 0.180) // #2C2C2E
        case .strawberry: return Color(red: 0.231, green: 0.114, blue: 0.161) // #3B1D29
        case .sky: return Color(red: 0.090, green: 0.212, blue: 0.302)
        case .creamOrange: return Color(red: 0.239, green: 0.165, blue: 0.071)
        case .mint: return Color(red: 0.071, green: 0.212, blue: 0.141)
        case .grape: return Color(red: 0.165, green: 0.114, blue: 0.278)
        case .lemon: return Color(red: 0.227, green: 0.196, blue: 0.055)
        case .peach: return Color(red: 0.239, green: 0.137, blue: 0.090)
        case .deepSea: return Color(red: 0.090, green: 0.212, blue: 0.302)
        case .blackGold: return Color(red: 0.200, green: 0.169, blue: 0.071)
        case .sakura: return Color(red: 0.239, green: 0.141, blue: 0.188)
        case .kleinBlue: return Color(red: 0.063, green: 0.118, blue: 0.290)
        case .matcha: return Color(red: 0.141, green: 0.200, blue: 0.114)
        case .taro: return Color(red: 0.180, green: 0.141, blue: 0.271)
        case .caramel: return Color(red: 0.220, green: 0.153, blue: 0.106)
        case .mistBlue: return Color(red: 0.133, green: 0.192, blue: 0.251)
        case .wineRed: return Color(red: 0.220, green: 0.086, blue: 0.133)
        case .silverGray: return Color(red: 0.169, green: 0.180, blue: 0.200)
        case .californiaHaze: return Color(red: 0.251, green: 0.110, blue: 0.161)
        case .parisDawn: return Color(red: 0.141, green: 0.141, blue: 0.251)
        case .seoulAfterglow: return Color(red: 0.200, green: 0.110, blue: 0.220)
        case .hongKong1962: return Color(red: 0.071, green: 0.180, blue: 0.161)
        case .arrakisGold: return Color(red: 0.220, green: 0.149, blue: 0.071)
        case .auroraNight: return Color(red: 0.071, green: 0.180, blue: 0.200)
        }
    }
    // 次按钮上的字（浅色模式深一档，深色模式亮一档）
    func onSecondary(dark: Bool) -> Color {
        if dark {
            switch self {
            case .system: return Color.white
            case .black: return Color.white
            case .strawberry: return Color(red: 1.0, green: 0.620, blue: 0.741) // #FF9EBD
            case .sky: return Color(red: 0.549, green: 0.796, blue: 0.961)
            case .creamOrange: return Color(red: 1.0, green: 0.745, blue: 0.471)
            case .mint: return Color(red: 0.498, green: 0.890, blue: 0.682)
            case .grape: return Color(red: 0.769, green: 0.659, blue: 1.0)
            case .lemon: return Color(red: 1.0, green: 0.878, blue: 0.400)
            case .peach: return Color(red: 1.0, green: 0.690, blue: 0.541)
            case .deepSea: return Color(red: 0.549, green: 0.796, blue: 0.961)
            case .blackGold: return Color(red: 0.961, green: 0.839, blue: 0.482)
            case .sakura: return Color(red: 1.0, green: 0.761, blue: 0.839)
            case .kleinBlue: return Color(red: 0.663, green: 0.749, blue: 1.0)
            case .matcha: return Color(red: 0.718, green: 0.851, blue: 0.604)
            case .taro: return Color(red: 0.847, green: 0.780, blue: 1.0)
            case .caramel: return Color(red: 0.910, green: 0.725, blue: 0.541)
            case .mistBlue: return Color(red: 0.722, green: 0.824, blue: 0.918)
            case .wineRed: return Color(red: 0.941, green: 0.659, blue: 0.745)
            case .silverGray: return Color(red: 0.839, green: 0.851, blue: 0.871)
            case .californiaHaze: return Color(red: 1.0, green: 0.659, blue: 0.561)
            case .parisDawn: return Color(red: 0.851, green: 0.741, blue: 0.882)
            case .seoulAfterglow: return Color(red: 1.0, green: 0.620, blue: 0.780)
            case .hongKong1962: return Color(red: 0.561, green: 0.851, blue: 0.741)
            case .arrakisGold: return Color(red: 0.961, green: 0.780, blue: 0.482)
            case .auroraNight: return Color(red: 0.482, green: 0.910, blue: 0.780)
            }
        }
        switch self {
        case .system: return Color(red: 0.067, green: 0.067, blue: 0.067) // #111111
        case .black: return Color(red: 0.133, green: 0.133, blue: 0.133) // #222222
        case .strawberry: return Color(red: 0.839, green: 0.200, blue: 0.424) // #D6336C
        case .sky: return Color(red: 0.082, green: 0.396, blue: 0.651)
        case .creamOrange: return Color(red: 0.698, green: 0.369, blue: 0.0)
        case .mint: return Color(red: 0.082, green: 0.478, blue: 0.275)
        case .grape: return Color(red: 0.357, green: 0.180, blue: 0.651)
        case .lemon: return Color(red: 0.541, green: 0.427, blue: 0.0)
        case .peach: return Color(red: 0.698, green: 0.290, blue: 0.122)
        case .deepSea: return Color(red: 0.086, green: 0.290, blue: 0.420)
        case .blackGold: return Color(red: 0.478, green: 0.373, blue: 0.0)
        case .sakura: return Color(red: 0.651, green: 0.239, blue: 0.408)
        case .kleinBlue: return Color(red: 0.0, green: 0.184, blue: 0.655)
        case .matcha: return Color(red: 0.247, green: 0.380, blue: 0.161)
        case .taro: return Color(red: 0.396, green: 0.286, blue: 0.612)
        case .caramel: return Color(red: 0.478, green: 0.278, blue: 0.122)
        case .mistBlue: return Color(red: 0.239, green: 0.373, blue: 0.510)
        case .wineRed: return Color(red: 0.482, green: 0.118, blue: 0.231)
        case .silverGray: return Color(red: 0.294, green: 0.314, blue: 0.345)
        case .californiaHaze: return Color(red: 0.580, green: 0.180, blue: 0.290)
        case .parisDawn: return Color(red: 0.290, green: 0.251, blue: 0.510)
        case .seoulAfterglow: return Color(red: 0.580, green: 0.180, blue: 0.420)
        case .hongKong1962: return Color(red: 0.078, green: 0.329, blue: 0.290)
        case .arrakisGold: return Color(red: 0.510, green: 0.329, blue: 0.078)
        case .auroraNight: return Color(red: 0.051, green: 0.420, blue: 0.361)
        }
    }
}

enum Tokens {
    static let spaceXS: CGFloat = 4
    static let spaceS: CGFloat = 8
    static let spaceM: CGFloat = 12
    static let spaceL: CGFloat = 16
    static let spaceXL: CGFloat = 24
    // 页面左右边距：和 insetGrouped 列表卡片边缘对齐，按钮/搜索/卡片不参差
    static let pageMargin: CGFloat = 20
    static let radius: CGFloat = 16
    static let buttonRadius: CGFloat = 12
    static let avatarSize: CGFloat = 52
    // 苹果简约：浅灰底 + 白卡（深色：黑底 + 深灰卡），主按钮色跟主题走
    static func pageBackground(dark: Bool) -> Color {
        if AppTheme.current == .system {
            return dark ? Color.black
                        : Color(red: 0.949, green: 0.949, blue: 0.969) // #F2F2F7
        }
        return dark ? Color.black : Color(red: 0.961, green: 0.961, blue: 0.969) // #F5F5F7
    }
    static func cardBackground(dark: Bool) -> Color {
        dark ? Color(red: 0.11, green: 0.11, blue: 0.12) : Color.white
    }
    // 系统主题搜索框是灰胶囊；其他主题保持白卡底
    static func searchBackground(dark: Bool) -> Color {
        if AppTheme.current == .system {
            return dark ? Color(red: 0.173, green: 0.173, blue: 0.180)
                        : Color(red: 0.914, green: 0.914, blue: 0.933) // #E9E9EE
        }
        return cardBackground(dark: dark)
    }
    // 主按钮/次按钮/胶囊/开关颜色跟「我的」里选的主题走；
    // 系统主题浅色黑、深色白，字体颜色跟系统走
    static func primary(dark: Bool) -> Color {
        if AppTheme.current == .system { return dark ? Color.white : Color.black }
        return AppTheme.current.primary
    }
    static func onPrimary(dark: Bool) -> Color {
        if AppTheme.current == .system { return dark ? Color.black : Color.white }
        return AppTheme.current.onPrimary
    }
    static func secondaryButtonBackground(dark: Bool) -> Color {
        dark ? AppTheme.current.secondaryBackgroundDark
             : AppTheme.current.secondaryBackground
    }
    static func onSecondaryButton(dark: Bool) -> Color {
        AppTheme.current.onSecondary(dark: dark)
    }
    static let satisfiedGreen = Color(red: 0.07, green: 0.47, blue: 0.19)
    // 提醒色：浅色底上文字对比度 >= 4.5，深色底用亮一档
    static func warnColor(level: Int, dark: Bool) -> Color {
        switch level {
        case 3: return dark ? Color(red: 1.0, green: 0.36, blue: 0.34)
                             : Color(red: 0.42, green: 0.02, blue: 0.06)
        case 2: return dark ? Color(red: 1.0, green: 0.45, blue: 0.42)
                             : Color(red: 0.72, green: 0.08, blue: 0.10)
        case 1: return dark ? Color(red: 1.0, green: 0.62, blue: 0.25)
                             : Color(red: 0.66, green: 0.32, blue: 0.0)
        default: return .secondary
        }
    }
    static func warnBackground(level: Int, dark: Bool) -> Color {
        switch level {
        case 3: return dark ? Color(red: 0.24, green: 0.05, blue: 0.06) : Color(red: 0.98, green: 0.87, blue: 0.88)
        case 2: return dark ? Color(red: 0.16, green: 0.07, blue: 0.07) : Color(red: 0.99, green: 0.93, blue: 0.93)
        case 1: return dark ? Color(red: 0.17, green: 0.11, blue: 0.05) : Color(red: 0.99, green: 0.95, blue: 0.89)
        default: return cardBackground(dark: dark)
        }
    }
}

enum Haptics {
    // 复用生成器并预热，点按时不临时创建（创建+准备有延迟）
    private static let notification = UINotificationFeedbackGenerator()
    private static let impact = UIImpactFeedbackGenerator(style: .light)
    static func success() {
        notification.notificationOccurred(.success)
        notification.prepare()
    }
    static func tap() {
        impact.impactOccurred()
        impact.prepare()
    }
}

// MARK: - 微交互（一个组件一个动词，动作少、眼睛跟得上）
// 按钮：按下去。弹簧收稳（阻尼大、不回弹晃动），点行进详情时
// 按压动画不和系统推页动画叠在一起晃；只做 transform 缩放，
// 不改布局、不重排，列表里用也不卡。
struct PressSpringButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.92 : 1)
            .scaleEffect(x: configuration.isPressed ? scale * 0.995 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.82),
                       value: configuration.isPressed)
            .scaleEffect(y: configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.86),
                       value: configuration.isPressed)
    }
}

// 游戏账单自绘钱包图标：上面灰色卡片露出，下面黑色钱包身带白扣。
// 尺寸跟底部导航其他图标同级（22x20），五格按钮大小一样，
// 加号和钱包不要大一圈（用户2026-12-28定）；深色模式钱包身变白、扣变黑。
struct WalletBillIcon: View {
    var body: some View {
        ZStack {
            // 露出的灰色卡片
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.secondary.opacity(0.55))
                .frame(width: 17, height: 12)
                .offset(y: -4)
            // 黑色钱包身
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color.primary)
                .frame(width: 22, height: 15)
                .offset(y: 3)
            // 白扣
            Circle()
                .fill(Color(.systemBackground))
                .frame(width: 4, height: 4)
                .offset(x: 7, y: 3)
        }
        .frame(width: 22, height: 20)
    }

    // 渲染成图片给系统 TabBar 用（自绘视图它不显示）
    @MainActor static let uiImage: UIImage = {
        let renderer = ImageRenderer(content: WalletBillIcon())
        renderer.scale = 3
        return renderer.uiImage ?? UIImage()
    }()
}

// 列表行滑入：行第一次出现时从下方 20pt 滑上来 + 96% 放大 + 淡入
// （112 的 10pt 真机感觉不到动画，用户定 20pt，靠提前缓冲治掉帧不减动画）。
// 演过一次不再重演：滑出去不重置，返回上一页行直接在位，不重新淡入。
// 只动 offset/opacity 两个 transform，不改布局、不加模糊阴影、
// 不在滚动时重算行内容，Xs Max 快速滑动也不卡。
// 不用 iOS 17 的 scrollTransition：Xs Max 是 iOS 16 用不了，且 List 里不一定生效。
struct ListRowScrollInModifier: ViewModifier {
    var index: Int = 0
    @State private var appeared = false

    func body(content: Content) -> some View {
        content
            // iOS 16 老机型只淡入，不缩放不位移：缩放会裁头像边、滑动掉帧
            .opacity(appeared ? 1 : 0)
            .onAppear {
                guard !appeared else { return }
                // 前 8 行错开（每行晚 0.03 秒），后面的行滑到时立刻演
                let delay = index < 8 ? Double(index) * 0.03 : 0
                withAnimation(.spring(response: 0.38, dampingFraction: 0.86)
                                .delay(delay)) {
                    appeared = true
                }
            }
    }
}

extension View {
    func listRowScrollIn(index: Int = 0) -> some View {
        modifier(ListRowScrollInModifier(index: index))
    }
}

// 列表滑动动画（首页/最近/详情/搜索共用，用户看预览点头，2026-12-25）：行滑到屏幕中间变大变实，
// 滑到上下边变小变淡，每次滑都有效果。跟滚动位置走，不是一次性入场。
// iOS 17+ 用 visualEffect 只动 transform 不重算行内容；
// Xs Max iOS 16 没有这个开关，退回原来的入场动画
struct HomeRowScrollEffect: ViewModifier {
    var index: Int = 0
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.visualEffect { view, proxy in
                let frame = proxy.frame(in: .global)
                let screenH = UIScreen.main.bounds.height
                let d = min(abs(frame.midY - screenH / 2) / (screenH / 2), 1)
                // 中间的行清楚，往上下边开始变小（2026-12-25 用户看预览点头）；
                // 变淡晚一点：底部导航红线上面不淡，过了红线才淡（用户画线定）
                let scaleT = min(max(0, (d - 0.55) / 0.45), 1)
                let fadeT = min(max(0, (d - 0.82) / 0.18), 1)
                let scale = 1 - scaleT * 0.12
                let opacity = 1 - fadeT * 0.50
                return view.scaleEffect(scale).opacity(opacity)
            }
        } else {
            // iOS 16 老机型不做入场动画，滑动跟手优先
            content
        }
    }
}

// 开关：翻过去。圆钮滑动时横向拉伸（液体感），落位后弹回圆形；
// 颜色跟主题 primary，无阴影无模糊。
struct LiquidToggle: View {
    @Binding var isOn: Bool
    var label: String
    var hint: String
    @Environment(\.colorScheme) var colorScheme
    @State private var stretching = false
    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap()
            // 一次滑过去：拉伸和滑动同一个动画，不分两段，免得看着一顿一顿
            withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                stretching = true
                isOn.toggle()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.19) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                    stretching = false
                }
            }
        } label: {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(isOn ? Tokens.primary(dark: colorScheme == .dark)
                               : Color.secondary.opacity(colorScheme == .dark ? 0.35 : 0.25))
                    .frame(width: 52, height: 30)
                Capsule()
                    .fill(Color.white)
                    .frame(width: pressed ? 31 : (stretching ? 32 : 26), height: 26)
                    .offset(x: isOn ? (pressed ? 19 : (stretching ? 18 : 24)) : 2)
            }
            .frame(width: 52, height: 30)
            .contentShape(Capsule())
            // 按钮反馈：按下去缩小，松手弹回再滑
            .scaleEffect(pressed ? 0.92 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.62), value: pressed)
        }
        .buttonStyle(.plain)
        .onLongPressGesture(minimumDuration: 0, pressing: { pressing in
            pressed = pressing
        }, perform: {})
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "开" : "关")
        .accessibilityHint(hint)
    }
}

// 搜索框：有字时清除按钮从右侧「捏」出来（缩放+滑入），没字收起。
struct SearchClearButton: View {
    var action: () -> Void
    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.secondary)
        }
        .buttonStyle(PressSpringButtonStyle(scale: 0.88))
        .accessibilityLabel("清空搜索")
        .transition(.scale(scale: 0.4, anchor: .trailing)
                        .combined(with: .opacity)
                        .combined(with: .move(edge: .trailing)))
    }
}

// MARK: - 玻璃效果自动适配
// iOS 26+（如 15 Pro Max）用真 Liquid Glass；
// iOS 16–25（Xs Max）用渐变 + 顶部高光描边仿玻璃：
// 不做背景模糊、不加阴影，悬在滚动列表上也不每帧离屏合成，不卡。
// glassEffect 是 iOS 26 SDK（Xcode 26 / Swift 6.2）才有的符号，
// 编译环境 SDK 太旧时整段条件编译掉，只剩仿玻璃，照样能编。
enum GlassShapeKind {
    case capsule
    case circle
    case rounded(CGFloat)
    var shape: AnyShape {
        switch self {
        case .capsule: return AnyShape(Capsule())
        case .circle: return AnyShape(Circle())
        case .rounded(let r): return AnyShape(RoundedRectangle(cornerRadius: r))
        }
    }
}

struct AdaptiveGlassModifier: ViewModifier {
    var tint: Color?
    var fallback: Color
    // 渐变主题主按钮：双色渐变填充（静态，不卡）；nil 走纯色
    var gradient: [Color]? = nil
    var kind: GlassShapeKind = .capsule
    var interactive: Bool = true
    var enabled: Bool = true
    // 套在真玻璃容器里面的选中胶囊只仿玻璃，避免玻璃叠玻璃发灰
    var useRealGlass: Bool = true
    @Environment(\.colorScheme) var colorScheme

    @ViewBuilder
    func body(content: Content) -> some View {
        if !enabled {
            content
                .background(fallback)
                .clipShape(kind.shape)
        } else if gradient != nil {
            fakeGlass(content)
        } else {
            #if compiler(>=6.2)
            if useRealGlass, #available(iOS 26.0, *) {
                realGlass(content)
            } else {
                fakeGlass(content)
            }
            #else
            fakeGlass(content)
            #endif
        }
    }

    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    @ViewBuilder
    private func realGlass(_ content: Content) -> some View {
        let glass: Glass = tint.map { Glass.regular.tint($0).interactive(interactive) }
            ?? Glass.regular.interactive(interactive)
        switch kind {
        case .capsule:
            content.glassEffect(glass, in: Capsule())
        case .circle:
            content.glassEffect(glass, in: Circle())
        case .rounded(let r):
            content.glassEffect(glass, in: RoundedRectangle(cornerRadius: r))
        }
    }
    #endif

    // 仿玻璃：同色渐变（上亮下实）+ 顶部高光 + 一圈渐变描边，
    // 全是静态填充，滚动时不重算、不模糊背景
    private func fakeGlass(_ content: Content) -> some View {
        let dark = colorScheme == .dark
        return content
            .background {
                // 高光层垫在文字下面，字不发糊
                ZStack {
                    kind.shape.fill(
                        LinearGradient(
                            colors: gradient ?? [fallback.opacity(dark ? 0.92 : 0.88), fallback],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    kind.shape.fill(
                        LinearGradient(
                            colors: [Color.white.opacity(dark ? 0.16 : 0.28), Color.clear],
                            startPoint: .top, endPoint: .center))
                }
            }
            .overlay {
                kind.shape.stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(dark ? 0.45 : 0.9),
                                 Color.black.opacity(dark ? 0.3 : 0.12)],
                        startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .clipShape(kind.shape)
            // 老系统没真玻璃，靠描边+投影撑出浮起感，不再灰蒙蒙一坨
            .shadow(color: Color.black.opacity(dark ? 0.35 : 0.14),
                    radius: 10, y: 4)
    }
}

extension View {
    func adaptiveGlass(tint: Color?, fallback: Color,
                       kind: GlassShapeKind = .capsule,
                       interactive: Bool = true,
                       enabled: Bool = true,
                       useRealGlass: Bool = true,
                       gradient: [Color]? = nil) -> some View {
        modifier(AdaptiveGlassModifier(tint: tint, fallback: fallback, gradient: gradient,
                                       kind: kind,
                                       interactive: interactive, enabled: enabled,
                                       useRealGlass: useRealGlass))
    }
    // 主按钮底：渐变主题双色渐变，纯色主题原玻璃
    func primaryGlass(kind: GlassShapeKind = .capsule, enabled: Bool = true) -> some View {
        adaptiveGlass(tint: AppTheme.current.primary,
                      fallback: enabled ? AppTheme.current.primary : Color.secondary.opacity(0.35),
                      kind: kind, enabled: enabled, gradient: AppTheme.current.gradientColors)
    }
}

// 胶囊分段切换：选中主题色底，未选浅灰底灰字；全 App 同类切换统一用这个
struct CapsuleSegmentedPicker: View {
    // 不订阅 store：body 不用它，订阅只会让每次发布都重绘这个小控件
    @Binding var useCustomDate: Bool
    @Environment(\.colorScheme) var colorScheme
    @Namespace private var pillNamespace

    var body: some View {
        let dark = colorScheme == .dark
        HStack(spacing: Tokens.spaceXS) {
            segment(title: "按天数", selected: !useCustomDate, dark: dark) {
                useCustomDate = false
            }
            segment(title: "选日期时间", selected: useCustomDate, dark: dark) {
                useCustomDate = true
            }
        }
        .padding(Tokens.spaceXS)
        .background(
            Capsule().fill(dark ? Color.white.opacity(0.12)
                                : Color(red: 0.929, green: 0.929, blue: 0.941)) // 浅灰 #EDEDF0
        )
        // 选中底 spring 滑过去，不生硬跳变
    }

    private func segment(title: String, selected: Bool, dark: Bool,
                         action: @escaping () -> Void) -> some View {
        Button {
            if !selected { Haptics.tap() }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.68)) {
                action()
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(selected ? .bold : .medium))
                .foregroundColor(selected ? Tokens.onPrimary(dark: dark) : .secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background {
                    if selected {
                        Capsule().fill(Tokens.primary(dark: dark))
                            .matchedGeometryEffect(id: "segmentPill", in: pillNamespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressSpringButtonStyle(scale: 0.98))
    }
}

// 页面底色：浅灰 #F5F5F7 / 深色黑底，列表白卡浮在上面
struct PageBackground: ViewModifier {
    @Environment(\.colorScheme) var colorScheme
    func body(content: Content) -> some View {
        content.background(Tokens.pageBackground(dark: colorScheme == .dark).ignoresSafeArea())
    }
}
extension View {
    func pageBackground() -> some View { modifier(PageBackground()) }
    // List/Form 去掉系统底色，露出页面浅灰底，行是白卡（insetGrouped）
    @ViewBuilder
    func cardList() -> some View {
        // 底部留白和「我的」页统一（用户定）：系统分组列表自己还会加一截
        // section 间距和底部边距，iOS 17+ 把这两截去掉，只留下面
        // ListBottomSpacer 的一小条；老系统没有这个开关，保持原样
        if #available(iOS 17.0, *) {
            self.listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .listSectionSpacing(0)
                .contentMargins(.bottom, 0, for: .scrollContent)
        } else {
            // iOS 16：去掉系统默认最小行高，行高跟新系统一致不撑高
            self.listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, 0)
        }
    }
}

// 列表底部留白行：全部页面统一成「我的」页那一小条（用户定）。
// 全部页面统一成「我的」页那一小条（真机量过约 30）：
// 列表系统自己还会加约 26 的底部边距，留白行只补 4，
// 合起来和「我的」页一样。117 留 24 时真机量到约 50，比「我的」多一截只是空白行，不渲染内容，滑动不卡
struct ListBottomSpacer: View {
    var height: CGFloat = 50
    var body: some View {
        // iOS 16 系统自己多加一截底部边距，留白行相应减小，两边总高一致
        let h: CGFloat = {
            if #available(iOS 17.0, *) { return height }
            return max(height - 26, 4)
        }()
        Color.clear
            .frame(height: h)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .accessibilityHidden(true)
    }
}

// MARK: - 数据模型

struct GameItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var iconURL: String?
    var lastLogin: Date
    // 已封禁标记：可选值，旧数据没有这个字段时解码为 nil（默认未标记），不丢数据；
    // CK 同步只更新 lastLogin/iconURL，不会清掉标记。旧版「已拉黑/封禁」合并标记存在 banned 里，兼容为已封禁
    var banned: Bool?
    var isBanned: Bool { banned == true }
    // 已拉黑标记：和封禁分开，可同时标；旧数据/旧备份没有这个字段时解码为 nil
    var blocked: Bool?
    var isBlocked: Bool { blocked == true }
    // CK 同步后接口查不到这个已添加游戏：标记为没注册，记录保留不删除；
    // 可选值兼容旧数据/旧备份，下次接口查到或手动记录时清除
    var notRegistered: Bool?
    var isNotRegistered: Bool { notRegistered == true }
    // 接口返回的战力/分数描述（如地下城「抗魔20.0万」），同步时更新；可选兼容旧数据
    var scoreDesc: String?
    // 刚添加、还没记录过登录时间：添加不算记录，显示未记录，
    // 不进最近在玩、不算超15/超30；同步到真时间或手动记录后清除
    var noRecord: Bool?
    var isNoRecord: Bool { noRecord == true }
    // 手动点记录的时间：只有点过记录才显示记录成功，同步到的今天不算
    var manualRecordedAt: Date?
    // 旧版飞车标签字段：只留着解码旧数据/旧备份，加载时迁移到账号标签后清掉，
    // 界面不再显示、不再编辑（用户2026-12-27改定：标签打在账号上）
    var customTag: String?
    var customTagColor: String?
    // QQ飞车区服/游戏名（用户2026-12-27定）：抓包证实同步接口没有昵称/区服字段
    // （game_score 只有段位），手动填一次记着。同步只改时间/图标/段位，不覆盖这两项。
    // 可选值兼容旧数据/旧备份，备份存整个账号自动带上
    var serverZone: String?
    var gameNickname: String?
    var visibleServerZone: String? {
        guard let zone = serverZone?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !zone.isEmpty else { return nil }
        return zone
    }
    var visibleGameNickname: String? {
        guard let nick = gameNickname?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !nick.isEmpty else { return nil }
        return nick
    }
    var isQQSpeed: Bool { CKParser.normalizedName(name).contains("qq飞车") }
    // 天数按实际间隔向下取整，满24小时算1天
    // （12月14日21:49到12月21日00:44是6天多，微信显示6天）
    var daysAgo: Int { daysAgo(now: Date()) }
    func daysAgo(now: Date) -> Int { Self.daysAgo(since: lastLogin, now: now) }
    static func daysAgo(since date: Date, now: Date = Date()) -> Int {
        let diff = now.timeIntervalSince(date)
        if diff <= 0 { return 0 }
        return Int(diff / 86400)
    }
    var level: Int { level(now: Date()) }
    func level(now: Date) -> Int {
        if isNotRegistered || isNoRecord { return 0 }
        let days = daysAgo(now: now)
        return days >= 30 ? 2 : (days > 15 ? 1 : 0)
    }
    // 回归门槛：天天酷跑15天满足，其他游戏30天；
    // 名字规范化后包含天天酷跑就算（带括号后缀等也认）
    var returnThreshold: Int {
        CKParser.normalizedName(name).contains("天天酷跑") ? 15 : 30
    }
    var isReturnQualified: Bool { isReturnQualified(now: Date()) }
    func isReturnQualified(now: Date) -> Bool {
        !isNotRegistered && !isNoRecord && daysAgo(now: now) >= returnThreshold
    }
    var dayText: String { isNoRecord ? "未记录" : GameItem.elapsedText(since: lastLogin) }
    func dayText(now: Date) -> String {
        isNoRecord ? "未记录" : GameItem.elapsedText(since: lastLogin, now: now)
    }

    // 显示分档：分钟 / 小时 / 天（超过30天也按天数，如90天前），具体日期在小字里保留；
    // 超过365天按日历算年月，如一年1个月前、两年3个月前，整年只显示一年前/两年前
    static func elapsedText(since date: Date, now: Date = Date()) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        let minutes = Int(seconds / 60)
        if minutes < 1 { return "刚刚在玩" }
        if minutes < 60 { return "\(minutes)分钟前在玩" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)小时前在玩" }
        let days = max(1, daysAgo(since: date, now: now))
        // 不写"昨天"：满24小时算1天，19号23:47到21号凌晨也是1天，
        // 写昨天会对不上日期。多少天就写多少天。
        if days > 365 {
            let parts = Calendar.current.dateComponents([.year, .month], from: date, to: now)
            var years = max(0, parts.year ?? 0)
            var months = max(0, parts.month ?? 0)
            years += months / 12
            months %= 12
            years = max(1, years)
            let yearNames = ["", "一", "两", "三", "四", "五", "六", "七", "八", "九", "十"]
            let yearText = years < yearNames.count ? "\(yearNames[years])年" : "\(years)年"
            if months == 0 { return "\(yearText)前在玩" }
            return "\(yearText)\(months)个月前在玩"
        }
        return "\(days)天前在玩"
    }
}

// 超15/超30统计缓冲：主线程渲染用，不跨线程
enum WarnCountCache {
    static var shared: [UUID: (signature: Int, day: Date, orange: Int, red: Int)] = [:]
}

struct WeChatAccount: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var avatarFileName: String?
    var games: [GameItem] = []
    // 信用分不足标签：可选值，旧数据没有这个字段时解码为 nil（默认无标签），不丢数据
    var lowCredit: Bool?
    var isLowCredit: Bool { lowCredit == true }
    // 限制所有社交标签：可选值，旧数据/旧备份没有这个字段时解码为 nil（默认无标签），不丢数据；
    // 备份直接存整个账号，这个字段自动带上
    var socialRestricted: Bool?
    var isSocialRestricted: Bool { socialRestricted == true }
    // 账号已拉黑标签（信用分够但奖励领不了）：可选值，旧数据/旧备份没有时解码为 nil；
    // 不记天数、不自动解除，手动标手动取消
    var accountBlocked: Bool?
    var isAccountBlocked: Bool { accountBlocked == true }
    // 腾讯游戏信用分：可选值，旧数据/旧备份没有时解码为 nil
    var creditScore: Int?
    var creditUpdatedAt: Date?
    // 凭证是 QQ 还是微信扫的：可选，旧数据没有时为 nil
    var creditPlatform: String?
    // 删除弹窗等文案按平台叫：QQ 号不能写成微信号，没标平台就叫账号
    var accountKindLabel: String {
        switch creditPlatform {
        case "QQ": return "QQ号"
        case "微信": return "微信号"
        default: return "账号"
        }
    }
    var qbBalance: Int?
    // 账号自定义标签（用户2026-12-27定）：首页名字下面彩色胶囊，长按账号改；
    // 可选值兼容旧数据/旧备份，备份存整个账号自动带上
    var customTag: String?
    var customTagColor: String?
    var visibleCustomTag: String? {
        guard let tag = customTag?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !tag.isEmpty else { return nil }
        return tag
    }
    // 打上「回归」标签的账号，详情里 QQ飞车 才显示活跃天数活动区
    var hasReturnTag: Bool { visibleCustomTag?.contains("回归") == true }
    // 回归活动：开始日期（yyyy-MM-dd，打标签当天）和已活跃日期集合；
    // 只记开始日期之后的登录，之前的登录不倒算。可选兼容旧数据/旧备份
    var returnActivityStartDay: String?
    var returnActiveDays: [String]?
    var returnActiveDayCount: Int {
        guard let start = returnActivityStartDay else { return 0 }
        return Set((returnActiveDays ?? []).filter { $0 >= start }).count
    }
    // 自然天键 yyyy-MM-dd：手动拼，不新建 DateFormatter，渲染/记录都不贵
    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    // 一次遍历同时数橙/红，行渲染时不扫多遍；分档不重叠：
    // 超15天=16-29天，超30天=30天及以上（包含60天以上，不单独显示超60天）
    var warnCounts: (orange: Int, red: Int) {
        warnCounts(now: Date())
    }
    func warnCounts(now: Date) -> (orange: Int, red: Int) {
        // 提前缓冲：同一天、游戏没变化时直接用算好的，滚动时不现算。
        // 签名只做整数加法，比逐个游戏算天数便宜得多
        var signature = games.count
        for game in games {
            signature &+= Int(game.lastLogin.timeIntervalSince1970)
                &+ (game.isNotRegistered ? 7 : 0) &+ (game.isNoRecord ? 13 : 0)
        }
        let day = Calendar.current.startOfDay(for: now)
        if let hit = WarnCountCache.shared[id],
           hit.signature == signature, hit.day == day {
            return (hit.orange, hit.red)
        }
        var orange = 0, red = 0
        for game in games where !game.isNotRegistered && !game.isNoRecord {
            let days = game.daysAgo(now: now)
            if days >= 30 { red += 1 }
            else if days > 15 { orange += 1 }
        }
        WarnCountCache.shared[id] = (signature, day, orange, red)
        return (orange, red)
    }
    var orangeCount: Int { warnCounts.orange }
    var redCount: Int { warnCounts.red }
}


// 备份文件格式：账号+游戏+头像（头像数据 base64 进 JSON）+每号 CK。
// cks 可选：旧备份没有这个字段，照常解码导入（只是没 CK 恢复）。
struct BackupPayload: Codable {
    var version: Int
    var exportedAt: Date
    var accounts: [WeChatAccount]
    var avatars: [String: Data]
    var cks: [String: CKCredential]?
    // 信用分链接凭证：可选，旧备份没有时照常导入
    var creditCKs: [String: CKCredential]?
    // QQ 扫码登录 CK：可选，旧备份没有时照常导入
    var qqCreditCKs: [String: CKCredential]?
    // 旧版全局区服名单：只留着解码旧备份，导入时不直接用，
    // 改从各账号各游戏已填的区服迁移（230起按账号+游戏分开存）
    var savedZones: [String]?
    // 区服名单（230起）：键=账号ID|游戏ID，值=这个号这个游戏保存过的区；
    // 可选，旧备份没有时照常导入（从账号已填区服自动收）
    var savedZonesByGame: [String: [String]]?
    // 游戏账单：记录+接口绑定+接口钥匙（跟 CK 一样含钥匙，备份别发别人）
    var gameBillRecords: [GameBillRecord]?
    var gameBillBindings: [GameBillBinding]?
    var gameBillCredentials: [String: GameBillCredential]?
    // 待到账游戏名单（appName）：可选，旧备份没有时照常导入
    var gameBillPendingApps: [String]?
    var gameCount: Int { accounts.reduce(0) { $0 + $1.games.count } }
    var ckCount: Int { cks?.count ?? 0 }
    var creditCKCount: Int { creditCKs?.count ?? 0 }
    var qqCreditCKCount: Int { qqCreditCKs?.count ?? 0 }
}

enum BackupError: LocalizedError {
    case badFile
    case unsupportedVersion
    case restoreFailed
    var errorDescription: String? {
        switch self {
        case .badFile: return "这个文件不是游戏记录的备份，或者已经损坏"
        case .unsupportedVersion: return "备份版本太新，请先更新 App 再导入"
        case .restoreFailed: return "恢复失败，原来的数据没有改动"
        }
    }
}

// 回归活跃通知里逐个号的一行：名字正常色、状态按颜色（已登录绿/没登录红/满3天橙）；
// 天数文字灰色，只有已活跃天数的阿拉伯数字变颜色且大一号粗体（1蓝/2橙/3绿，0灰）
struct ReturnNoticeLine: Codable, Equatable {
    var accountID: UUID
    var accountName: String
    // logged=今天已登录，notLogged=今天还没登录，full=已满3天
    var state: String
    var activeDays: Int
    // 手动填的飞车区服/游戏名快照：可选，旧通知数据没有时照常解码
    var serverZone: String?
    var gameNickname: String?
    var statusText: String {
        switch state {
        case "logged": return "今天已登录"
        case "full": return "已满3天"
        default: return "今天还没登录"
        }
    }
    var daysText: String {
        state == "notLogged"
            ? "已活跃\(activeDays)天，还差\(max(0, 3 - activeDays))天"
            : "已活跃\(activeDays)天"
    }
    // 数字后面那截灰色文字：「还差X天」里的数字也保持灰色，只有已活跃天数变色
    var daysSuffixText: String {
        state == "notLogged"
            ? "天，还差\(max(0, 3 - activeDays))天"
            : "天"
    }
    var daysNumberColor: Color {
        switch activeDays {
        case 1: return .blue
        case 2: return .orange
        case 3...: return .green
        default: return .secondary
        }
    }
    var plainText: String {
        var head = accountName
        if let zone = serverZone, !zone.isEmpty { head += " \(zone)" }
        if let nick = gameNickname, !nick.isEmpty { head += " \(nick)" }
        return "\(head) \(statusText)，\(daysText)"
    }
}

// 同步时弹的本地通知在 App 前台也要显示横幅，不然同步完什么都看不到
final class ReturnNoticePresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReturnNoticePresenter()
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler:
            @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

// 信用分变化通知（App 内）：每天自动查分后和旧分对比，发生变化就存一条，
// 首页右上角小铃铛红点显示未读数，点开看谁从多少分变到多少分。
// 没变、第一次查（没有旧分）不存。手动查分不走这里，不打扰。
// 存本机 UserDefaults，重启还在；最多留最近 100 条，旧的自动挤掉。
struct CreditChangeNotice: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var accountID: UUID
    // 名字存快照：账号改名/删掉后通知里仍能看清是谁
    var accountName: String
    // 通知种类：nil/creditChange=信用分变化，creditExpired=信用分接口失效，
    // gameExpired=游戏接口失效。旧数据没有这个字段，照常解码
    var kind: String?
    var oldScore: Int?
    var newScore: Int?
    // Q币变动通知：旧/新余额，单位分（显示除100）。可选，旧数据照常解码
    var oldQB: Int?
    var newQB: Int?
    // 回归活跃通知逐号明细：可选，旧数据没有时照常解码
    var returnLines: [ReturnNoticeLine]?
    var date: Date = Date()
    var isRead: Bool = false

    var title: String {
        switch kind {
        case "creditExpired": return "\(accountName)信用分接口已失效"
        case "gameExpired": return "\(accountName)游戏查询接口已失效"
        case "returnActivity": return "QQ飞车回归活跃通知"
        case "qbChange": return "\(accountName)Q币发生变化"
        default: return "\(accountName)信用分发生变化"
        }
    }
    var subtitle: String {
        switch kind {
        case "creditExpired": return "请重新扫码授权"
        case "gameExpired": return "请重新对接"
        case "returnActivity":
            return (returnLines ?? []).map(\.plainText).joined(separator: "\n")
        case "qbChange":
            let old = oldQB ?? 0, new = newQB ?? 0
            let delta = String(format: "%.2f", Double(abs(new - old)) / 100)
            let balance = String(format: "%.2f", Double(new) / 100)
            return (new > old ? "增加 \(delta)" : "减少 \(delta)")
                + "，现在余额 \(balance)"
        default: return "\(oldScore ?? 0) → \(newScore ?? 0)"
        }
    }

    static let storageKey = "wechatGame.creditNotices.v1"

    static func loadAll() -> [CreditChangeNotice] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CreditChangeNotice].self,
                                                      from: data) else { return [] }
        // 通知只留最近 3 天，打开 App 时过期的自动清掉
        let cutoff = Calendar.current.date(byAdding: .day, value: -3, to: Date())
            ?? Date()
        return decoded.filter { $0.date >= cutoff }
    }

    static func saveAll(_ notices: [CreditChangeNotice]) {
        if let data = try? JSONEncoder().encode(notices) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

final class AppStore: ObservableObject {
    @Published var accounts: [WeChatAccount] = [] { didSet { scheduleSave() } }
    @Published var lastQBDiag: String?
    @Published var lastPunishDiag: String?
    @Published var qbSeparateIDs: Set<UUID> = []
    // 已存 CK 的微信号 id 集合（CK 本体存钥匙串，不进 accounts.json）
    @Published var ckAccountIDs: Set<UUID> = []
    // 已存信用分链接的微信号 id 集合（凭证本体存钥匙串，与游戏 CK 分开）
    @Published var creditAccountIDs: Set<UUID> = []
    // 已存 QQ 登录 CK 的号 id 集合（CK 本体存钥匙串，与信用分链接分开）
    @Published var qqCreditAccountIDs: Set<UUID> = []
    // 游戏账单绑定与记录（钥匙在钥匙串，loadGameBill 启动时读本机）
    @Published var gameBillBindings: [GameBillBinding] = []
    @Published var gameBillRecords: [GameBillRecord] = []
    // 账单汇总缓存（232）：启动读盘时算好，进账单页直接显示旧值，
    // 不再先显示累计0再刷新；同步中/失败也不归零不清账单
    @Published var gameBillTotalFen = 0
    @Published var gameBillTodayFen = 0
    @Published var gameBillMonthFen = 0
    @Published var gameBillPendingFen = 0
    // 待到账游戏名单（没上线领不到现金的游戏）：长按记录标一次，
    // 该游戏现金不计已到账汇总，单独算待到账。存本机，备份带上
    @Published var gameBillPendingApps: [String] =
        UserDefaults.standard.stringArray(
            forKey: "wechatGame.gameBillPendingApps.v1") ?? [] {
        didSet {
            UserDefaults.standard.set(
                gameBillPendingApps,
                forKey: "wechatGame.gameBillPendingApps.v1")
        }
    }
    func toggleGameBillPending(appName: String) {
        if gameBillPendingApps.contains(appName) {
            gameBillPendingApps.removeAll { $0 == appName }
        } else {
            gameBillPendingApps.append(appName)
        }
        refreshGameBillSummary()
    }
    // 汇总只在记录/待到账变化时算一次，账单页滑动不重算
    func refreshGameBillSummary() {
        let cal = Calendar.current
        let nowC = cal.dateComponents([.year, .month, .day], from: Date())
        let pendingApps = Set(gameBillPendingApps)
        var total = 0, today = 0, month = 0, pending = 0
        for record in gameBillRecords {
            let isPending = pendingApps.contains(record.appName)
            let fen = isPending ? 0 : (record.amountFen ?? 0)
            if isPending { pending += record.amountFen ?? 0 }
            total += fen
            let c = cal.dateComponents([.year, .month, .day],
                                       from: record.date)
            if c.year == nowC.year && c.month == nowC.month {
                month += fen
                if c.day == nowC.day { today += fen }
            }
        }
        gameBillTotalFen = total; gameBillTodayFen = today
        gameBillMonthFen = month; gameBillPendingFen = pending
    }
    // 保存的区服名单（230起按账号+游戏分开存，不能混）：
    // 键=账号ID|游戏ID，值=这个号这个游戏保存过的区。填区服保存时自动进
    // 对应名单，胶囊点选，长按只删当前账号当前游戏的；切换选择不删名单，
    // 选了苹果区，之前保存的安卓区胶囊还在。存本机 UserDefaults，
    // 备份导出导入按账号+游戏带上
    @Published var savedZonesByGame: [String: [String]] =
        UserDefaults.standard.dictionary(
            forKey: "wechatGame.savedZonesByGame.v2") as? [String: [String]] ?? [:] {
        didSet {
            UserDefaults.standard.set(
                savedZonesByGame, forKey: "wechatGame.savedZonesByGame.v2")
        }
    }
    // 固定胶囊不进名单、不能删
    static let fixedZones = ["苹果区", "安卓区"]
    static func zoneKey(accountID: UUID, gameID: UUID) -> String {
        "\(accountID.uuidString)|\(gameID.uuidString)"
    }
    // 这个号这个游戏保存过的区（不含固定胶囊）
    func savedZones(accountID: UUID, gameID: UUID) -> [String] {
        savedZonesByGame[Self.zoneKey(accountID: accountID, gameID: gameID)] ?? []
    }
    func rememberZone(_ zone: String, accountID: UUID, gameID: UUID) {
        let z = zone.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = Self.zoneKey(accountID: accountID, gameID: gameID)
        guard !z.isEmpty, !Self.fixedZones.contains(z),
              !(savedZonesByGame[key]?.contains(z) ?? false) else { return }
        savedZonesByGame[key, default: []].append(z)
    }
    func deleteSavedZone(_ zone: String, accountID: UUID, gameID: UUID) {
        let key = Self.zoneKey(accountID: accountID, gameID: gameID)
        savedZonesByGame[key]?.removeAll { $0 == zone }
        if savedZonesByGame[key]?.isEmpty == true {
            savedZonesByGame.removeValue(forKey: key)
        }
    }
    // 把各账号各游戏已填过的区收进各自名单（230首次打开迁移旧数据/
    // 导入备份时），去重保序；只加不删，不动其他数据
    func collectSavedZones(from source: [WeChatAccount]) {
        var merged = savedZonesByGame
        for account in source {
            for game in account.games {
                guard let z = game.visibleServerZone,
                      !Self.fixedZones.contains(z) else { continue }
                let key = Self.zoneKey(accountID: account.id, gameID: game.id)
                if !(merged[key]?.contains(z) ?? false) {
                    merged[key, default: []].append(z)
                }
            }
        }
        if merged != savedZonesByGame { savedZonesByGame = merged }
    }
    // 信用分变化通知列表（App 内小铃铛）：新的在最前面，存本机 UserDefaults
    @Published var creditNotices: [CreditChangeNotice] = CreditChangeNotice.loadAll() {
        didSet { scheduleNoticeSave() }
    }
    // 通知落盘防抖后台写（同 accounts 的 scheduleSave 模式）：
    // 同步时连续改通知只编码写一次，不在主线程同步 JSON 编码卡滑动
    private let noticeSaveQueue = DispatchQueue(label: "wechatGame.noticeSave",
                                                qos: .utility)
    private var pendingNoticeSave: DispatchWorkItem?
    private func scheduleNoticeSave() {
        let snapshot = creditNotices
        pendingNoticeSave?.cancel()
        let work = DispatchWorkItem { CreditChangeNotice.saveAll(snapshot) }
        pendingNoticeSave = work
        noticeSaveQueue.asyncAfter(deadline: .now() + 0.3, execute: work)
    }
    var unreadCreditNoticeCount: Int {
        creditNotices.reduce(0) { $0 + ($1.isRead ? 0 : 1) }
    }

    // 通知只留最近 3 天，超出的自动清理
    func pruneOldNotices() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -3, to: Date())
            ?? Date()
        if creditNotices.contains(where: { $0.date < cutoff }) {
            creditNotices.removeAll { $0.date < cutoff }
        }
    }

    // 每天自动查分发现变化时存一条未读通知；分数没变不存
    func addCreditNotice(accountID: UUID, name: String, oldScore: Int, newScore: Int) {
        guard oldScore != newScore else { return }
        pruneOldNotices()
        creditNotices.insert(
            CreditChangeNotice(accountID: accountID, accountName: name,
                               oldScore: oldScore, newScore: newScore),
            at: 0)
        if creditNotices.count > 100 {
            creditNotices.removeLast(creditNotices.count - 100)
        }
    }

    // 接口失效通知：同账号同种类一天只提醒一次，免得每次同步都刷一条。
    // kind: creditExpired=信用分接口，gameExpired=游戏接口
    func addExpiredNotice(accountID: UUID, kind: String) {
        guard let account = accounts.first(where: { $0.id == accountID })
        else { return }
        pruneOldNotices()
        let exists = creditNotices.contains {
            $0.accountID == accountID && $0.kind == kind
                && Calendar.current.isDateInToday($0.date)
        }
        guard !exists else { return }
        creditNotices.insert(
            CreditChangeNotice(accountID: accountID, accountName: account.name,
                               kind: kind),
            at: 0)
        if creditNotices.count > 100 {
            creditNotices.removeLast(creditNotices.count - 100)
        }
    }

    // Q币余额落账（用户2026-12-27定）：每次同步查到都和上次存的比，
    // 变了存一条通知（小铃铛）+ 弹本地通知，写清账号、增减、现余额；
    // 第一次查到（没旧余额）只存不通知，没变不通知。
    // 同号同一天同一次增减（旧→新相同）不重复存/弹，免得反复同步轰炸。
    // qb 单位分，显示除100。
    @MainActor
    func applyQB(_ qb: Int, accountID: UUID) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID })
        else { return }
        let old = accounts[a].qbBalance
        // 余额没变不赋值：赋值会触发整页发布+落盘，同步时白白掉帧
        guard old != qb else { return }
        accounts[a].qbBalance = qb
        guard let old else { return }
        pruneOldNotices()
        let exists = creditNotices.contains {
            $0.accountID == accountID && $0.kind == "qbChange"
                && $0.oldQB == old && $0.newQB == qb
                && Calendar.current.isDateInToday($0.date)
        }
        guard !exists else { return }
        let notice = CreditChangeNotice(
            accountID: accountID, accountName: accounts[a].name,
            kind: "qbChange", oldQB: old, newQB: qb)
        creditNotices.insert(notice, at: 0)
        if creditNotices.count > 100 {
            creditNotices.removeLast(creditNotices.count - 100)
        }
        let center = UNUserNotificationCenter.current()
        center.delegate = ReturnNoticePresenter.shared
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.subtitle
            content.sound = .default
            let request = UNNotificationRequest(
                identifier: "qbChange.\(accountID.uuidString)."
                    + WeChatAccount.dayKey(Date()) + ".\(old)-\(qb)",
                content: content, trigger: nil)
            center.add(request) { _ in }
        }
    }

    // 回归活跃通知（用户2026-12-27定）：不是定时提醒，是同步完成后刷新。
    // 所有打了回归标签的号逐个列明：今天已登录/还没登录/已满3天、已活跃几天。
    // 列表里只保留一条，同步刷新更新同一条，不每次同步新增一条刷屏；
    // 内容没变不重新标未读。有号今天没登录时弹一次本地通知，
    // 当天同内容不重复弹；全部登录/满3天只更新列表不弹，不打扰。
    func refreshReturnActivityNotice() {
        pruneOldNotices()
        let today = WeChatAccount.dayKey(Date())
        let lines: [ReturnNoticeLine] = accounts.filter(\.hasReturnTag).map { account in
            let count = account.returnActiveDayCount
            let loggedToday = (account.returnActiveDays ?? []).contains(today)
                && (account.returnActivityStartDay.map { today >= $0 } ?? false)
            let state = count >= 3 ? "full" : (loggedToday ? "logged" : "notLogged")
            let speed = account.games.first(where: \.isQQSpeed)
            return ReturnNoticeLine(accountID: account.id,
                                    accountName: account.name,
                                    state: state,
                                    activeDays: min(count, 3),
                                    serverZone: speed?.visibleServerZone,
                                    gameNickname: speed?.visibleGameNickname)
        }
        guard !lines.isEmpty else {
            // 没回归标签的号了，旧的回归通知一并去掉
            if creditNotices.contains(where: { $0.kind == "returnActivity" }) {
                creditNotices.removeAll { $0.kind == "returnActivity" }
            }
            return
        }
        let changed = creditNotices.first(where: { $0.kind == "returnActivity" })?
            .returnLines != lines
        // 内容没变不删不插：以前每次同步都删+插，哪怕一模一样，
        // 白触发发布和落盘；本地通知的同日去重在下面照常走
        if changed {
            let notice = CreditChangeNotice(
                accountID: lines[0].accountID, accountName: "QQ飞车回归活跃",
                kind: "returnActivity", returnLines: lines)
            var notices = creditNotices
            notices.removeAll { $0.kind == "returnActivity" }
            notices.insert(notice, at: 0)
            if notices.count > 100 {
                notices.removeLast(notices.count - 100)
            }
            creditNotices = notices
        }
        // 有号今天没登录才弹本地通知；当天同内容只弹一次
        guard lines.contains(where: { $0.state == "notLogged" }) else { return }
        let body = lines.map(\.plainText).joined(separator: "\n")
        let signature = today + "|" + body
        let key = "wechatGame.returnNoticePushed.v1"
        guard UserDefaults.standard.string(forKey: key) != signature else { return }
        UserDefaults.standard.set(signature, forKey: key)
        let center = UNUserNotificationCenter.current()
        center.delegate = ReturnNoticePresenter.shared
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "QQ飞车回归活跃通知"
            content.body = body
            content.sound = .default
            let request = UNNotificationRequest(
                identifier: "returnActivity." + today,
                content: content, trigger: nil)
            center.add(request) { _ in }
        }
    }

    // 用户定：变化通知改用历史分接口 user_report，不再只跟上次比。
    // 历史条目按日期排序，相邻两条分数不同就存一条通知；
    // 同账号同日期同新分已存过的不重复存。返回存了几条。
    @discardableResult
    func addHistoryCreditNotices(accountID: UUID, name: String,
                                 entries: [(date: Date, score: Int)]) -> Int {
        pruneOldNotices()
        let cutoff = Calendar.current.date(byAdding: .day, value: -3, to: Date())
            ?? Date()
        let sorted = entries.sorted { $0.date < $1.date }
        var added = 0
        for i in sorted.indices.dropFirst() {
            let old = sorted[i - 1], new = sorted[i]
            guard old.score != new.score, new.date >= cutoff else { continue }
            let exists = creditNotices.contains {
                $0.accountID == accountID && $0.newScore == new.score
                    && ($0.kind == nil || $0.kind == "creditChange")
                    && Calendar.current.isDate($0.date, inSameDayAs: new.date)
            }
            guard !exists else { continue }
            creditNotices.insert(
                CreditChangeNotice(accountID: accountID, accountName: name,
                                   oldScore: old.score, newScore: new.score,
                                   date: new.date), at: 0)
            added += 1
        }
        if creditNotices.count > 100 {
            creditNotices.removeLast(creditNotices.count - 100)
        }
        return added
    }

    // 拉历史分：wx.gamesafe.qq.com/api/plat/user_report，带信用分 Cookie。
    // 字段名未在真机核对过：递归找带分数和日期的条目，找不到返回空，
    // 调用方退回旧的跟上次对比，不猜着硬写死字段。
    func fetchCreditHistory(accountID: UUID) async -> [(date: Date, score: Int)] {
        let cookie = QQCreditStore.load(accountID: accountID)?.cookie
            ?? CreditStore.load(accountID: accountID)?.cookie
        guard let cookie, !cookie.isEmpty,
              let url = URL(string: "https://wx.gamesafe.qq.com/api/plat/user_report")
        else { return [] }
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        req.setValue(cookie, forHTTPHeaderField: "Cookie")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let root = try? JSONSerialization.jsonObject(with: data)
        else { return [] }
        var entries: [(date: Date, score: Int)] = []
        func scoreOf(_ dict: [String: Any]) -> Int? {
            for key in ["total_score", "credit_score", "score", "creditScore"] {
                if let n = dict[key] as? NSNumber { return n.intValue }
                if let s = dict[key] as? String, let v = Int(s) { return v }
            }
            return nil
        }
        func dateOf(_ dict: [String: Any]) -> Date? {
            for key in ["date", "time", "day", "create_time", "update_time",
                        "record_date", "stat_date"] {
                if let n = dict[key] as? NSNumber {
                    let v = n.doubleValue
                    return Date(timeIntervalSince1970: v > 1e12 ? v / 1000 : v)
                }
                if let s = dict[key] as? String {
                    let f = DateFormatter()
                    f.locale = Locale(identifier: "en_US_POSIX")
                    for fmt in ["yyyy-MM-dd", "yyyy/MM/dd", "yyyy-MM-dd HH:mm:ss",
                                "yyyyMMdd"] {
                        f.dateFormat = fmt
                        if let d = f.date(from: String(s.prefix(fmt.count))) {
                            return d
                        }
                    }
                }
            }
            return nil
        }
        func walk(_ value: Any) {
            if let dict = value as? [String: Any] {
                if let s = scoreOf(dict), let d = dateOf(dict) {
                    entries.append((d, s))
                }
                dict.values.forEach(walk)
            } else if let arr = value as? [Any] {
                arr.forEach(walk)
            }
        }
        walk(root)
        return entries
    }

    // 点开小铃铛看过就全标已读，红点清零；记录本身留着能回看
    func markAllCreditNoticesRead() {
        guard creditNotices.contains(where: { !$0.isRead }) else { return }
        creditNotices = creditNotices.map { notice in
            var copy = notice
            copy.isRead = true
            return copy
        }
    }
    // 自动同步开关（「我的」页面）：打开后打开 App 自动同步有 CK 的号；
    // 状态存本机 UserDefaults，默认关
    // 主题颜色（「我的」页面选）：整个 App 按钮/胶囊/开关跟着变，
    // 存本机 UserDefaults，重启还在；新装默认黑色，已选过的不覆盖
    @Published var theme: AppTheme = AppTheme.current {
        didSet {
            AppTheme.current = theme
            UserDefaults.standard.set(theme.rawValue, forKey: "wechatGame.theme.v1")
        }
    }
    @Published var autoSyncEnabled: Bool =
        UserDefaults.standard.bool(forKey: "wechatGame.autoSync.v1") {
        didSet {
            UserDefaults.standard.set(autoSyncEnabled, forKey: "wechatGame.autoSync.v1")
        }
    }
    // CK 同步勾选添加新游戏开关（「我的」页面）：开=单号同步后列全部游戏勾选，
    // 已添加默认勾选更新、未添加可勾选加入；关=只更新已添加，不弹窗。
    // 默认开（没存过时为 true），状态存本机 UserDefaults
    @Published var ckPickNewGamesEnabled: Bool =
        UserDefaults.standard.object(forKey: "wechatGame.ckPickNewGames.v1") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(ckPickNewGamesEnabled,
                                      forKey: "wechatGame.ckPickNewGames.v1")
        }
    }
    // 最近在玩小头像开关（「我的」页面）：开=号名黑金胶囊前显示账号小头像，
    // 关=只显示号名胶囊。默认开（没存过时为 true），状态存本机 UserDefaults
    @Published var recentShowAccountAvatar: Bool =
        UserDefaults.standard.object(forKey: "wechatGame.recentShowAccountAvatar.v1") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(recentShowAccountAvatar,
                                      forKey: "wechatGame.recentShowAccountAvatar.v1")
        }
    }
    private let saveQueue = DispatchQueue(label: "wechatGame.save", qos: .utility)
    private var pendingSave: DispatchWorkItem?

    // 目录 URL 只算一次缓存：以前每次访问都 createDirectory，
    // scheduleSave 每次落盘都连带反复 syscall。static let 线程安全只初始化一次
    private static let cachedDir: URL = {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("wechatGame", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    private static let cachedAvatarDir: URL = {
        let d = cachedDir.appendingPathComponent("avatars", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    private static let cachedIndexURL: URL =
        cachedDir.appendingPathComponent("accounts.json")
    private var dir: URL { Self.cachedDir }
    private var avatarDir: URL { Self.cachedAvatarDir }
    private var indexURL: URL { Self.cachedIndexURL }

    init() {
        // 只读已有本机数据；新装没有 accounts.json 时保持空列表，由用户自己添加。
        load()
        loadGameBill()
        // 230迁移：已填区服按账号+游戏收进各自名单，旧全局名单清掉不用
        collectSavedZones(from: accounts)
        UserDefaults.standard.removeObject(forKey: "wechatGame.savedZones.v1")
        ckAccountIDs = Set(accounts.map(\.id).filter { CKStore.load(accountID: $0) != nil })
        creditAccountIDs = Set(accounts.map(\.id).filter { CreditStore.load(accountID: $0) != nil })
        qqCreditAccountIDs = Set(accounts.map(\.id).filter { QQCreditStore.load(accountID: $0) != nil })
        // 后台预热头像和已缓存图标，第一次滑动不现解码
        let avatarDirectory = avatarDir
        let avatarFiles = accounts.compactMap { account -> (fileURL: URL, key: String)? in
            guard let f = account.avatarFileName else { return nil }
            return (avatarDirectory.appendingPathComponent(f), "avatar-" + f)
        }
        var seenIcons = Set<String>()
        var iconURLs: [URL] = []
        for account in accounts {
            for game in account.games {
                if let s = game.iconURL, seenIcons.insert(s).inserted,
                   let url = URL(string: s) {
                    iconURLs.append(url)
                }
            }
        }
        ImageCache.prewarm(avatars: avatarFiles, iconURLs: iconURLs)
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([WeChatAccount].self, from: data) else { return }
        accounts = Self.migrateLegacyGameTags(decoded)
    }
    // 旧版标签在飞车记录上：账号没标签时把飞车的标签搬到账号上，搬完清掉游戏上的，
    // 免得用户清了账号标签后下次加载又冒出来。旧备份导入同样走这里
    static func migrateLegacyGameTags(_ input: [WeChatAccount]) -> [WeChatAccount] {
        var result = input
        for a in result.indices {
            if result[a].visibleCustomTag == nil,
               let game = result[a].games.first(where: {
                   $0.isQQSpeed && !($0.customTag ?? "")
                       .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
               }) {
                result[a].customTag = game.customTag
                result[a].customTagColor = game.customTagColor
                // 搬过来的若是回归标签，活动从今天开始记，旧登录不倒算
                if result[a].hasReturnTag, result[a].returnActivityStartDay == nil {
                    result[a].returnActivityStartDay = WeChatAccount.dayKey(Date())
                    result[a].returnActiveDays = []
                }
            }
            for g in result[a].games.indices {
                result[a].games[g].customTag = nil
                result[a].games[g].customTagColor = nil
            }
        }
        return result
    }
    // 回归活动记一天：只有打了回归标签的账号、QQ飞车、活动开始日之后的自然天才记；
    // 同一天多次只记一次。手动改登录时间不走这里，不会误加
    // 在本地副本上记活跃天，调用方改完一次赋值，只发布一次
    private func noteReturnActiveDay(account: inout WeChatAccount,
                                     game: GameItem, loginDate: Date) {
        guard account.hasReturnTag, game.isQQSpeed,
              let start = account.returnActivityStartDay else { return }
        let key = WeChatAccount.dayKey(loginDate)
        guard key >= start, key <= WeChatAccount.dayKey(Date()) else { return }
        var days = account.returnActiveDays ?? []
        guard !days.contains(key) else { return }
        days.append(key)
        account.returnActiveDays = days.sorted()
    }
    // 保存合并到后台队列防抖：连续改数据只写一次盘，不卡主线程滑动
    private func scheduleSave() {
        let snapshot = accounts
        let url = indexURL
        pendingSave?.cancel()
        let work = DispatchWorkItem {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
        pendingSave = work
        saveQueue.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    func account(_ id: UUID) -> WeChatAccount? { accounts.first { $0.id == id } }

    func avatarImage(for account: WeChatAccount) -> UIImage? {
        guard let f = account.avatarFileName else { return nil }
        // 走内存缓存 + 按显示尺寸解码，不再每行渲染都读盘解码原图
        return ImageCache.localImage(fileURL: avatarDir.appendingPathComponent(f),
                                     key: "avatar-" + f)
    }

    func avatarImageAsync(for account: WeChatAccount) async -> UIImage? {
        guard let f = account.avatarFileName else { return nil }
        return await Self.avatarImageAsync(fileName: f)
    }

    // 静态版：AvatarView 不再订阅整个 store，只传文件名加载，
    // 任何账号变化不再连带重绘每个头像
    static func avatarImageAsync(fileName: String) async -> UIImage? {
        await ImageCache.localImageAsync(
            fileURL: cachedAvatarDir.appendingPathComponent(fileName),
            key: "avatar-" + fileName)
    }

    func addAccount(name: String, image: UIImage?, platform: String? = nil) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var fileName: String?
        if let image, let data = Self.scaledJPEG(image) {
            let dest = UUID().uuidString + ".jpg"
            try? data.write(to: avatarDir.appendingPathComponent(dest))
            fileName = dest
        }
        accounts.append(WeChatAccount(name: trimmed, avatarFileName: fileName, creditPlatform: platform))
    }

    @discardableResult
    func updateAvatar(accountID: UUID, image: UIImage) -> Bool {
        guard let i = accounts.firstIndex(where: { $0.id == accountID }),
              let data = Self.scaledJPEG(image) else { return false }
        let dest = UUID().uuidString + ".jpg"
        do { try data.write(to: avatarDir.appendingPathComponent(dest)) }
        catch { return false }
        accounts[i].avatarFileName = dest
        return true
    }

    // 批量添加（截图识别勾选后）：一次 append 完，只触发一次保存，不逐个写盘
    func addAccountsBatch(_ items: [(name: String, image: UIImage?)], platform: String? = nil) {
        var newAccounts: [WeChatAccount] = []
        newAccounts.reserveCapacity(items.count)
        for item in items {
            let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            var fileName: String?
            if let image = item.image, let data = Self.scaledJPEG(image) {
                let dest = UUID().uuidString + ".jpg"
                try? data.write(to: avatarDir.appendingPathComponent(dest))
                fileName = dest
            }
            newAccounts.append(WeChatAccount(name: trimmed, avatarFileName: fileName, creditPlatform: platform))
        }
        guard !newAccounts.isEmpty else { return }
        accounts.append(contentsOf: newAccounts)
    }

    func deleteAccount(_ account: WeChatAccount) {
        CKStore.delete(accountID: account.id)
        ckAccountIDs.remove(account.id)
        CreditStore.delete(accountID: account.id)
        creditAccountIDs.remove(account.id)
        QQCreditStore.delete(accountID: account.id)
        qqCreditAccountIDs.remove(account.id)
        if let f = account.avatarFileName {
            try? FileManager.default.removeItem(at: avatarDir.appendingPathComponent(f))
        }
        accounts.removeAll { $0.id == account.id }
        // 这个号各游戏的区服名单一并清掉，不留残留
        let prefix = account.id.uuidString + "|"
        savedZonesByGame = savedZonesByGame.filter { !$0.key.hasPrefix(prefix) }
    }

    // 信用分不足标签开关，存本机 accounts.json
    func setLowCredit(accountID: UUID, _ value: Bool) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].lowCredit = value ? true : nil
    }

    // 限制所有社交标签开关，和信用分不足互不影响，可同时标，存本机 accounts.json
    func setSocialRestricted(accountID: UUID, _ value: Bool) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].socialRestricted = value ? true : nil
    }

    // 账号已拉黑标签开关，和其他标记互不影响，可同时标，存本机 accounts.json
    func setAccountBlocked(accountID: UUID, _ value: Bool) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].accountBlocked = value ? true : nil
    }

    // 游戏操作都带微信号 id，每个号各记各的
    func record(accountID: UUID, gameID: UUID) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID }) else { return }
        // 本地副本改完一次赋值：逐字段改 accounts 会逐次发布整页
        var account = accounts[a]
        let now = Date()
        account.games[g].lastLogin = now
        account.games[g].notRegistered = nil
        account.games[g].noRecord = nil
        account.games[g].manualRecordedAt = now
        // 手动记录成功算今天登录：回归账号飞车活跃加一天（同日只加一次）
        noteReturnActiveDay(account: &account, game: account.games[g], loginDate: now)
        if account != accounts[a] { accounts[a] = account }
    }
    // 不小心点到记录：撤销恢复点之前的日期和标记
    func undoRecord(accountID: UUID, gameID: UUID, date: Date, notRegistered: Bool?,
                    noRecord: Bool? = nil) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID }) else { return }
        accounts[a].games[g].lastLogin = date
        accounts[a].games[g].notRegistered = notRegistered
        accounts[a].games[g].noRecord = noRecord
        accounts[a].games[g].manualRecordedAt = nil
        // 撤销记录：今天这天活跃也撤掉，下次真登录/同步会再记上
        if accounts[a].games[g].isQQSpeed {
            let today = WeChatAccount.dayKey(Date())
            accounts[a].returnActiveDays?.removeAll { $0 == today }
        }
    }
    func addGame(accountID: UUID, name: String, iconURL: String?, lastLogin: Date,
                 noRecord: Bool = false) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].games.append(GameItem(name: name, iconURL: iconURL,
                                          lastLogin: min(lastLogin, Date()),
                                          noRecord: noRecord ? true : nil))
    }
    // 自定义修改某个游戏的最后登录时间，保存后天数/橙红立刻重算
    func setLastLogin(accountID: UUID, gameID: UUID, date: Date) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID }) else { return }
        accounts[a].games[g].lastLogin = min(date, Date())
        accounts[a].games[g].notRegistered = nil
        accounts[a].games[g].noRecord = nil
    }
    // 已封禁标记开关，存本机 accounts.json
    func setBanned(accountID: UUID, gameID: UUID, _ value: Bool) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID }) else { return }
        accounts[a].games[g].banned = value ? true : nil
    }
    func applyPunishedGames(_ names: [String], accountID: UUID) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        for g in accounts[a].games.indices
        where names.contains(where: {
            accounts[a].games[g].name.contains($0) || $0.contains(accounts[a].games[g].name)
        }) {
            accounts[a].games[g].banned = true
        }
    }
    // 已拉黑标记开关，和封禁互不影响，可同时标
    func setBlocked(accountID: UUID, gameID: UUID, _ value: Bool) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID }) else { return }
        accounts[a].games[g].blocked = value ? true : nil
    }
    // 账号自定义标签：文字为空=清空（回归活动进度一并清，下次重新打从头记）；
    // 新打上回归标签时活动从今天开始，之前的登录不倒算；
    // 回归改成别的标签只隐藏活动区，进度保留，改回来接着记（没打回归期间登录不记）
    func setCustomTag(accountID: UUID, text: String, color: String) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let wasReturn = accounts[a].hasReturnTag
        accounts[a].customTag = trimmed.isEmpty ? nil : trimmed
        accounts[a].customTagColor = trimmed.isEmpty ? nil : color
        if trimmed.isEmpty {
            accounts[a].returnActivityStartDay = nil
            accounts[a].returnActiveDays = nil
        } else if accounts[a].hasReturnTag, !wasReturn,
                  accounts[a].returnActivityStartDay == nil {
            accounts[a].returnActivityStartDay = WeChatAccount.dayKey(Date())
            accounts[a].returnActiveDays = []
        }
    }
    // 手动填飞车区服/游戏名：空=清掉这一项；同步不覆盖，备份自动带上
    func setSpeedProfile(accountID: UUID, gameID: UUID,
                         zone: String, nickname: String) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }),
              let g = accounts[a].games.firstIndex(where: { $0.id == gameID })
        else { return }
        let z = zone.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        accounts[a].games[g].serverZone = z.isEmpty ? nil : z
        accounts[a].games[g].gameNickname = n.isEmpty ? nil : n
        if !z.isEmpty { rememberZone(z, accountID: accountID, gameID: gameID) }
    }
    func deleteGame(accountID: UUID, gameID: UUID) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].games.removeAll { $0.id == gameID }
        // 这个游戏的区服名单一并清掉，不留残留
        savedZonesByGame.removeValue(
            forKey: Self.zoneKey(accountID: accountID, gameID: gameID))
    }
    func containsGame(accountID: UUID, name: String) -> Bool {
        account(accountID)?.games.contains { $0.name == name } ?? false
    }

    // 一键记录选游戏用：
    // 所有微信号里已添加的游戏按名字去重汇总，图标取已有的
    var allGameSummaries: [(name: String, iconURL: String?, accountCount: Int, maxDaysAgo: Int)] {
        var byName: [String: (iconURL: String?, count: Int, maxDays: Int)] = [:]
        for account in accounts {
            for game in account.games {
                var entry = byName[game.name] ?? (nil, 0, 0)
                if entry.iconURL == nil { entry.iconURL = game.iconURL }
                entry.count += 1
                if !game.isNotRegistered && !game.isNoRecord {
                    entry.maxDays = max(entry.maxDays, game.daysAgo)
                }
                byName[game.name] = entry
            }
        }
        return byName.map { (name: $0.key, iconURL: $0.value.iconURL,
                             accountCount: $0.value.count, maxDaysAgo: $0.value.maxDays) }
            .sorted { $0.maxDaysAgo > $1.maxDaysAgo }
    }

    // 微信跟游戏一键记录：所选微信号 × 所选游戏全部更新为现在；
    // 某个号还没这个游戏的自动添加并记为今天
    func recordAccountsGames(accountIDs: Set<UUID>,
                             games: [(name: String, iconURL: String?)]) {
        let now = Date()
        // 全部账号×游戏在本地副本里改完，一次赋值只发布一次
        var updated = accounts
        for a in updated.indices where accountIDs.contains(updated[a].id) {
            for game in games {
                if let g = updated[a].games.firstIndex(where: { $0.name == game.name }) {
                    updated[a].games[g].lastLogin = now
                    updated[a].games[g].notRegistered = nil
                    updated[a].games[g].noRecord = nil
                    if updated[a].games[g].iconURL == nil {
                        updated[a].games[g].iconURL = game.iconURL
                    }
                    // 一键记录算今天登录，回归账号飞车活跃记一天
                    noteReturnActiveDay(account: &updated[a],
                                        game: updated[a].games[g], loginDate: now)
                } else {
                    let item = GameItem(name: game.name,
                                        iconURL: game.iconURL, lastLogin: now)
                    updated[a].games.append(item)
                    noteReturnActiveDay(account: &updated[a], game: item, loginDate: now)
                }
            }
        }
        if updated != accounts { accounts = updated }
    }

    // 一键添加游戏：把一个游戏加到所选所有微信号；
    // 某个号已经有这个游戏的不重复加，返回加了几个、跳过几个
    func addGameToAccounts(accountIDs: Set<UUID>, name: String, iconURL: String?,
                           lastLogin: Date, noRecord: Bool = false) -> (added: Int, skipped: Int) {
        var added = 0
        var skipped = 0
        var updated = accounts
        for a in updated.indices where accountIDs.contains(updated[a].id) {
            if updated[a].games.contains(where: { $0.name == name }) {
                skipped += 1
            } else {
                updated[a].games.append(GameItem(name: name, iconURL: iconURL,
                                                  lastLogin: min(lastLogin, Date()),
                                                  noRecord: noRecord ? true : nil))
                added += 1
            }
        }
        if updated != accounts { accounts = updated }
        return (added, skipped)
    }



    // MARK: 备份导出 / 导入
    // 备份含账号、游戏、头像和每号 CK（从钥匙串读出打包）；
    // 含 CK 的备份文件别发给别人，导出前界面会先提醒。

    func makeBackup() throws -> (data: Data, missingAvatars: Int, ckCount: Int, creditCKCount: Int) {
        var avatars: [String: Data] = [:]
        var missing = 0
        for account in accounts {
            guard let fileName = account.avatarFileName else { continue }
            let safeName = (fileName as NSString).lastPathComponent
            if let data = try? Data(contentsOf: avatarDir.appendingPathComponent(safeName)) {
                avatars[safeName] = data
            } else {
                missing += 1
            }
        }
        var cks: [String: CKCredential] = [:]
        var creditCKs: [String: CKCredential] = [:]
        var qqCreditCKs: [String: CKCredential] = [:]
        for account in accounts {
            if let credential = CKStore.load(accountID: account.id) {
                cks[account.id.uuidString] = credential
            }
            if let credential = CreditStore.load(accountID: account.id) {
                creditCKs[account.id.uuidString] = credential
            }
            if let credential = QQCreditStore.load(accountID: account.id) {
                qqCreditCKs[account.id.uuidString] = credential
            }
        }
        var billCredentials: [String: GameBillCredential] = [:]
        for binding in gameBillBindings {
            if let credential = GameBillStore.load(bindingID: binding.id) {
                billCredentials[binding.id.uuidString] = credential
            }
        }
        // 区服名单只带现存账号+游戏的，删掉的号/游戏不进备份
        let liveZoneKeys = Set(accounts.flatMap { account in
            account.games.map {
                Self.zoneKey(accountID: account.id, gameID: $0.id)
            }
        })
        let exportZones = savedZonesByGame.filter {
            liveZoneKeys.contains($0.key) && !$0.value.isEmpty
        }
        let payload = BackupPayload(version: 2, exportedAt: Date(),
                                    accounts: accounts, avatars: avatars,
                                    cks: cks.isEmpty ? nil : cks,
                                    creditCKs: creditCKs.isEmpty ? nil : creditCKs,
                                    qqCreditCKs: qqCreditCKs.isEmpty ? nil : qqCreditCKs,
                                    savedZonesByGame: exportZones.isEmpty ? nil : exportZones,
                                    gameBillRecords: gameBillRecords.isEmpty ? nil : gameBillRecords,
                                    gameBillBindings: gameBillBindings.isEmpty ? nil : gameBillBindings,
                                    gameBillCredentials: billCredentials.isEmpty ? nil : billCredentials,
                                    gameBillPendingApps: gameBillPendingApps.isEmpty ? nil : gameBillPendingApps)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try encoder.encode(payload), missing, cks.count, creditCKs.count)
    }

    func decodeBackup(_ data: Data) throws -> BackupPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var payload: BackupPayload
        do {
            payload = try decoder.decode(BackupPayload.self, from: data)
        } catch {
            throw BackupError.badFile
        }
        guard payload.version == 1 || payload.version == 2 else { throw BackupError.unsupportedVersion }
        guard payload.accounts.count <= 10000 else { throw BackupError.badFile }
        var accountIDs = Set<UUID>()
        var totalAvatarBytes = 0
        for account in payload.accounts {
            guard accountIDs.insert(account.id).inserted,
                  !account.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  account.games.count <= 10000 else { throw BackupError.badFile }
            var gameIDs = Set<UUID>()
            for game in account.games {
                guard gameIDs.insert(game.id).inserted,
                      !game.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                else { throw BackupError.badFile }
            }
        }
        // 凭证/头像逐条校验：不合格的只丢那一条，不连累整份备份。
        // 根因：QQ 游戏接口（get-recent-play-game，w.gamecenter.qq.com）
        // 和微信接口存同一个 CK 仓，旧校验只认微信 getmygamelist，
        // 备份里只要有一个 QQ 号的接口，整份导入就被判损坏。
        // QQ cURL 的 Cookie 也常超过旧的 8192 上限，一并放宽到 32768。
        func validCredential(_ key: String, _ credential: CKCredential,
                             _ allowed: [(prefix: String, marker: String)]) -> Bool {
            guard let id = UUID(uuidString: key), accountIDs.contains(id),
                  credential.url.count <= 8192,
                  (credential.cookie?.count ?? 0) <= 32768,
                  (credential.session?.count ?? 0) <= 8192 else { return false }
            return allowed.contains {
                credential.url.hasPrefix($0.prefix)
                    && credential.url.contains($0.marker)
            }
        }
        if let cks = payload.cks {
            payload.cks = cks.filter {
                validCredential($0.key, $0.value, [
                    ("https://game.weixin.qq.com/", "getmygamelist"),
                    ("https://w.gamecenter.qq.com/", "get-recent-play-game"),
                ])
            }
            if payload.cks?.isEmpty == true { payload.cks = nil }
        }
        if let creditCKs = payload.creditCKs {
            payload.creditCKs = creditCKs.filter {
                validCredential($0.key, $0.value, [
                    ("https://credit.gamesafe.qq.com/", "query_common_credit"),
                ])
            }
            if payload.creditCKs?.isEmpty == true { payload.creditCKs = nil }
        }
        if let qqCreditCKs = payload.qqCreditCKs {
            payload.qqCreditCKs = qqCreditCKs.filter {
                validCredential($0.key, $0.value, [
                    ("https://gamecredit.qq.com/", "query_common_credit"),
                ])
            }
            if payload.qqCreditCKs?.isEmpty == true { payload.qqCreditCKs = nil }
        }
        // 区服名单逐条清理：键必须是备份里现存的账号+游戏（防串号），
        // 区去空白、去重、限长，坏的只丢那条。旧备份只有全局名单时
        // 不直接用，导入后从各游戏已填区服迁移
        if let zonesByGame = payload.savedZonesByGame {
            let liveKeys = Set(payload.accounts.flatMap { account in
                account.games.map {
                    AppStore.zoneKey(accountID: account.id, gameID: $0.id)
                }
            })
            var cleaned: [String: [String]] = [:]
            for (key, zones) in zonesByGame where liveKeys.contains(key) {
                var seen = Set<String>()
                let list = zones.compactMap { raw -> String? in
                    let z = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !z.isEmpty, z.count <= 64,
                          !AppStore.fixedZones.contains(z),
                          seen.insert(z).inserted else { return nil }
                    return z
                }.prefix(200).map { $0 }
                if !list.isEmpty { cleaned[key] = list }
            }
            payload.savedZonesByGame = cleaned.isEmpty ? nil : cleaned
        }
        payload.savedZones = nil
        // 游戏账单逐条清理：坏的只丢那条，钥匙只认 myorder 地址
        if let records = payload.gameBillRecords {
            var seen = Set<String>()
            payload.gameBillRecords = records.filter {
                !$0.accountName.isEmpty && $0.accountName.count <= 64
                    && $0.appName.count <= 128 && $0.prizeName.count <= 256
                    && $0.ctime > 0 && seen.insert($0.id).inserted
            }.prefix(100000).map { $0 }
            if payload.gameBillRecords?.isEmpty == true { payload.gameBillRecords = nil }
        }
        if let bindings = payload.gameBillBindings {
            var seen = Set<UUID>()
            payload.gameBillBindings = bindings.filter {
                !$0.accountName.isEmpty && $0.accountName.count <= 64
                    && seen.insert($0.id).inserted
            }.prefix(200).map { $0 }
            if payload.gameBillBindings?.isEmpty == true { payload.gameBillBindings = nil }
        }
        if let credentials = payload.gameBillCredentials {
            let bindingIDs = Set((payload.gameBillBindings ?? []).map { $0.id.uuidString })
            payload.gameBillCredentials = credentials.filter {
                bindingIDs.contains($0.key)
                    && $0.value.url.hasPrefix("https://game.weixin.qq.com/")
                    && $0.value.url.contains("myorder")
                    && $0.value.url.count <= 8192
                    && $0.value.headers.count <= 64
                    && $0.value.headers.values.allSatisfy { $0.count <= 32768 }
            }
            if payload.gameBillCredentials?.isEmpty == true {
                payload.gameBillCredentials = nil
            }
        }
        if let pendingApps = payload.gameBillPendingApps {
            var seen = Set<String>()
            payload.gameBillPendingApps = pendingApps.compactMap { raw in
                let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty, name.count <= 128,
                      seen.insert(name).inserted else { return nil }
                return name
            }.prefix(200).map { $0 }
            if payload.gameBillPendingApps?.isEmpty == true {
                payload.gameBillPendingApps = nil
            }
        }
        // 头像坏/超限只丢那张，账号游戏照常恢复（恢复时缺头像自动置空）
        payload.avatars = payload.avatars.filter { _, avatarData in
            guard avatarData.count <= 5 * 1024 * 1024,
                  UIImage(data: avatarData) != nil else { return false }
            totalAvatarBytes += avatarData.count
            return totalAvatarBytes <= 50 * 1024 * 1024
        }
        return payload
    }

    // 覆盖恢复：先把头像全部写成新文件，再把备份里的 CK 写回钥匙串，
    // 都成功后才换账号；旧备份没 CK 的号导入后没 CK，要重新填。
    // CK 写失败就回滚原来的 CK 和新写的头像，原数据不动。
    func restoreBackup(_ payload: BackupPayload) throws {
        var restored = payload.accounts
        var writtenFiles: [URL] = []
        do {
            for index in restored.indices {
                // 未来时间按现在算，和手动添加/同步口径一致
                for gameIndex in restored[index].games.indices {
                    restored[index].games[gameIndex].lastLogin =
                        min(restored[index].games[gameIndex].lastLogin, Date())
                }
                guard let oldName = restored[index].avatarFileName else { continue }
                let safeName = (oldName as NSString).lastPathComponent
                guard let avatarData = payload.avatars[safeName] else {
                    restored[index].avatarFileName = nil
                    continue
                }
                let newName = UUID().uuidString + ".jpg"
                let dest = avatarDir.appendingPathComponent(newName)
                try avatarData.write(to: dest, options: .atomic)
                writtenFiles.append(dest)
                restored[index].avatarFileName = newName
            }
        } catch {
            for file in writtenFiles { try? FileManager.default.removeItem(at: file) }
            throw BackupError.restoreFailed
        }

        let oldAccounts = accounts
        let restoredCKs: [(UUID, CKCredential)] = (payload.cks ?? [:]).compactMap {
            guard let id = UUID(uuidString: $0.key) else { return nil }
            return (id, $0.value)
        }
        let restoredCreditCKs: [(UUID, CKCredential)] = (payload.creditCKs ?? [:]).compactMap {
            guard let id = UUID(uuidString: $0.key) else { return nil }
            return (id, $0.value)
        }
        let restoredQQCreditCKs: [(UUID, CKCredential)] = (payload.qqCreditCKs ?? [:]).compactMap {
            guard let id = UUID(uuidString: $0.key) else { return nil }
            return (id, $0.value)
        }
        // 先快照现有 CK 和信用分链接，写新凭证失败时一起回滚
        let touchedIDs = Set(oldAccounts.map(\.id) + restored.map(\.id))
        var oldCKs: [UUID: CKCredential] = [:]
        var oldCreditCKs: [UUID: CKCredential] = [:]
        var oldQQCreditCKs: [UUID: CKCredential] = [:]
        let oldBillBindings = gameBillBindings
        var oldBillCredentials: [UUID: GameBillCredential] = [:]
        for binding in oldBillBindings {
            if let credential = GameBillStore.load(bindingID: binding.id) {
                oldBillCredentials[binding.id] = credential
            }
        }
        let restoredBillBindings = payload.gameBillBindings ?? []
        let restoredBillCredentials: [(UUID, GameBillCredential)] =
            (payload.gameBillCredentials ?? [:]).compactMap {
                guard let id = UUID(uuidString: $0.key) else { return nil }
                return (id, $0.value)
            }
        for id in touchedIDs {
            if let credential = CKStore.load(accountID: id) { oldCKs[id] = credential }
            if let credential = CreditStore.load(accountID: id) { oldCreditCKs[id] = credential }
            if let credential = QQCreditStore.load(accountID: id) { oldQQCreditCKs[id] = credential }
        }
        do {
            for id in touchedIDs {
                CKStore.delete(accountID: id)
                CreditStore.delete(accountID: id)
                QQCreditStore.delete(accountID: id)
            }
            for (id, credential) in restoredCKs {
                try CKStore.save(credential, accountID: id)
            }
            for (id, credential) in restoredCreditCKs {
                try CreditStore.save(credential, accountID: id)
            }
            for (id, credential) in restoredQQCreditCKs {
                try QQCreditStore.save(credential, accountID: id)
            }
            for binding in oldBillBindings + restoredBillBindings {
                GameBillStore.delete(bindingID: binding.id)
            }
            for (id, credential) in restoredBillCredentials {
                try GameBillStore.save(credential, bindingID: id)
            }
        } catch {
            for id in touchedIDs {
                CKStore.delete(accountID: id)
                CreditStore.delete(accountID: id)
                QQCreditStore.delete(accountID: id)
            }
            for (id, credential) in oldCKs {
                try? CKStore.save(credential, accountID: id)
            }
            for (id, credential) in oldCreditCKs {
                try? CreditStore.save(credential, accountID: id)
            }
            for (id, credential) in oldQQCreditCKs {
                try? QQCreditStore.save(credential, accountID: id)
            }
            for binding in oldBillBindings + restoredBillBindings {
                GameBillStore.delete(bindingID: binding.id)
            }
            for (id, credential) in oldBillCredentials {
                try? GameBillStore.save(credential, bindingID: id)
            }
            for file in writtenFiles { try? FileManager.default.removeItem(at: file) }
            throw BackupError.restoreFailed
        }
        ckAccountIDs = Set(restoredCKs.map(\.0))
        creditAccountIDs = Set(restoredCreditCKs.map(\.0))
        qqCreditAccountIDs = Set(restoredQQCreditCKs.map(\.0))
        accounts = Self.migrateLegacyGameTags(restored)
        // 区名单跟备份走（按账号+游戏）：备份里的名单为准，
        // 再把各游戏已填的区补收进各自名单；旧备份没这字段就只靠补收迁移
        savedZonesByGame = payload.savedZonesByGame ?? [:]
        collectSavedZones(from: accounts)
        // 游戏账单跟备份走（旧备份没有就清空，跟 CK 口径一致）
        gameBillBindings = restoredBillBindings
        gameBillRecords = (payload.gameBillRecords ?? []).sorted { $0.ctime > $1.ctime }
        gameBillPendingApps = payload.gameBillPendingApps ?? []
        refreshGameBillSummary()
        saveGameBill()
        for account in oldAccounts {
            if let fileName = account.avatarFileName {
                let safeName = (fileName as NSString).lastPathComponent
                try? FileManager.default.removeItem(
                    at: avatarDir.appendingPathComponent(safeName))
            }
        }
    }

    // MARK: CK 同步（单号同步先列全部游戏勾选；一键同步只更新已添加）

    func hasCK(accountID: UUID) -> Bool { ckAccountIDs.contains(accountID) }

    func hasGameSync(accountID: UUID) -> Bool {
        hasCK(accountID: accountID) || qqCreditAccountIDs.contains(accountID)
            || QQCreditStore.load(accountID: accountID)?.cookie?.isEmpty == false
    }

    // 粘贴整条链接或 cURL 文本，解析出链接+Cookie 存钥匙串
    func saveCK(accountID: UUID, text: String) throws {
        let credential = text.contains("get-recent-play-game")
            ? try CKParser.parseQQ(text) : try CKParser.parse(text)
        try CKStore.save(credential, accountID: accountID)
        ckAccountIDs.insert(accountID)
    }

    func removeCK(accountID: UUID) {
        CKStore.delete(accountID: accountID)
        ckAccountIDs.remove(accountID)
    }

    // MARK: 腾讯游戏信用分同步（凭证与游戏 CK 分开存钥匙串）

    // 有信用分链接或 QQ 登录 CK 都算能查信用分
    func hasCreditCK(accountID: UUID) -> Bool {
        creditAccountIDs.contains(accountID) || qqCreditAccountIDs.contains(accountID)
    }

    func hasCreditLink(accountID: UUID) -> Bool { creditAccountIDs.contains(accountID) }

    func hasQQCredit(accountID: UUID) -> Bool { qqCreditAccountIDs.contains(accountID) }

    func setCreditPlatform(_ platform: String, accountID: UUID) {
        guard let i = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[i].creditPlatform = platform
    }

    func saveQQCredit(cookie: String, accountID: UUID) throws {
        try QQCreditStore.save(
            CKCredential(url: QQCreditFetcher.creditURL, cookie: cookie, session: nil),
            accountID: accountID)
        qqCreditAccountIDs.insert(accountID)
    }

    func removeQQCredit(accountID: UUID) {
        QQCreditStore.delete(accountID: accountID)
        qqCreditAccountIDs.remove(accountID)
    }

    func saveCreditCK(accountID: UUID, text: String) throws {
        let credential = try CreditParser.parse(text)
        try CreditStore.save(credential, accountID: accountID)
        creditAccountIDs.insert(accountID)
    }

    func removeCreditCK(accountID: UUID) {
        CreditStore.delete(accountID: accountID)
        creditAccountIDs.remove(accountID)
    }

    // 查一次信用分并存到账号；低于100自动标记信用分不足，
    // 100及以上自动取消该标记。返回分数。
    // 确认是接口失效（不是网络问题）时存一条失效通知，小铃铛提醒
    @MainActor
    func syncCredit(accountID: UUID) async throws -> Int {
        do {
            // 信用分总时限 5 秒（232）：以前查分+Q币+处罚串行，
            // 每个请求15-20秒超时，一键同步被一个号拖住转十几秒；
            // 超时记失败跳过，不拖住全部。超时报 network 不误存失效通知
            return try await withGameSyncTimeout(
                timeoutError: { CreditError.network("同步超时（5秒）") }
            ) { [self] in
                try await syncCreditInner(accountID: accountID)
            }
        } catch let error as CreditError {
            if case .expired = error {
                addExpiredNotice(accountID: accountID, kind: "creditExpired")
            }
            throw error
        }
    }

    @MainActor
    private func syncCreditInner(accountID: UUID) async throws -> Int {
        // 优先 QQ 登录 CK（活得久，每次直接查分）；失败再退回旧信用分链接。
        // 游戏接口走授权查分真机 -29，微信不认，不再试。
        if let qq = QQCreditStore.load(accountID: accountID),
           let cookie = qq.cookie, !cookie.isEmpty {
            do {
                let result = try await QQCreditFetcher.fetchScore(cookie: cookie)
                // 换信用分会话回来的 Cookie 不带游戏中心凭证，
                // gc_p_skey/gc_pt4_token 从旧的补回去，别覆盖掉
                var mergedCookie = result.cookie
                let oldPairs = QQCreditWebSession.parseCookie(cookie)
                let newPairs = QQCreditWebSession.parseCookie(result.cookie)
                for name in ["gc_p_skey", "gc_pt4_token"]
                where newPairs[name] == nil {
                    if let v = oldPairs[name] {
                        mergedCookie += "; \(name)=\(v)"
                    }
                }
                if mergedCookie != cookie {
                    try? saveQQCredit(cookie: mergedCookie, accountID: accountID)
                }
                do {
                    let qb = try await QQGameFetcher.fetchQB(cookie: mergedCookie)
                    applyQB(qb, accountID: accountID)
                    lastQBDiag = nil
                } catch { lastQBDiag = "\(error)" }
                qbSeparateIDs.remove(accountID)
                // 顺便查处罚：生效封号的游戏自动标已封禁，只加不删手动标记
                let (punished, punishDiag) = await QQCreditFetcher.fetchPunishedGames(cookie: mergedCookie)
                lastPunishDiag = punishDiag
                if !punished.isEmpty,
                   let a = accounts.firstIndex(where: { $0.id == accountID }) {
                    for g in accounts[a].games.indices
                    where punished.contains(where: {
                        accounts[a].games[g].name.contains($0) || $0.contains(accounts[a].games[g].name)
                    }) {
                        accounts[a].games[g].banned = true
                    }
                }
                return try applyCreditScore(result.score, accountID: accountID)
            } catch {
                qbSeparateIDs.insert(accountID)
                // 信用分失效也单独查一次Q币
                if let qb = try? await QQGameFetcher.fetchQB(cookie: cookie) {
                    applyQB(qb, accountID: accountID)
                }
                guard let credential = CreditStore.load(accountID: accountID) else {
                    throw error
                }
                let result = try await CreditFetcher.fetchScore(credential)
                saveRefreshedCreditCookie(result.cookie,
                                          credential: credential,
                                          accountID: accountID)
                return try applyCreditScore(result.score, accountID: accountID)
            }
        }
        guard let credential = CreditStore.load(accountID: accountID) else {
            throw CreditError.noLink
        }
        let result = try await CreditFetcher.fetchScore(credential)
        saveRefreshedCreditCookie(result.cookie, credential: credential,
                                  accountID: accountID)
        return try applyCreditScore(result.score, accountID: accountID)
    }

    // 查分成功后把服务器新发的 Cookie 存回钥匙串，下次用新钥匙
    private func saveRefreshedCreditCookie(_ cookie: String?,
                                           credential: CKCredential,
                                           accountID: UUID) {
        guard let cookie, !cookie.isEmpty, cookie != credential.cookie
        else { return }
        try? CreditStore.save(
            CKCredential(url: credential.url, cookie: cookie,
                         session: credential.session),
            accountID: accountID)
    }

    // 每天查一次信用分：过了 0 点第一次（打开 App / 凌晨 0 点后台任务 /
    // App 开着跨过 0 点）挨个查有凭证的号，今天查过就不再查。
    // 变化通知优先用历史分接口；拉不到历史才退回跟上次比。
    @MainActor
    func runDailyCreditCheckIfNeeded() async {
        let dayKey = "wechatGame.autoCreditDay.v1"
        let today = Calendar.current.startOfDay(for: Date())
        guard UserDefaults.standard.object(forKey: dayKey) as? Date != today
        else { return }
        UserDefaults.standard.set(today, forKey: dayKey)
        for account in accounts where hasCreditCK(accountID: account.id) {
            let oldScore = account.creditScore
            guard let newScore = try? await syncCredit(accountID: account.id)
            else { continue }
            let history = await fetchCreditHistory(accountID: account.id)
            if history.count >= 2 {
                addHistoryCreditNotices(
                    accountID: account.id, name: account.name, entries: history)
            } else if let oldScore {
                addCreditNotice(
                    accountID: account.id, name: account.name,
                    oldScore: oldScore, newScore: newScore)
            }
        }
    }

    @MainActor
    func syncQB(accountID: UUID) async throws -> Int {
        guard let qq = QQCreditStore.load(accountID: accountID),
              let cookie = qq.cookie, !cookie.isEmpty else {
            throw CreditError.noLink
        }
        let qb = try await QQGameFetcher.fetchQB(cookie: cookie)
        applyQB(qb, accountID: accountID)
        lastQBDiag = nil
        return qb
    }

    func gameCK(accountID: UUID) -> CKCredential? {
        CKStore.load(accountID: accountID)
    }

    // 授权页里查到的分数存进来，新会话 Cookie 一并存回钥匙串
    @MainActor
    func applyWebCreditScore(_ score: Int, cookie: String?,
                             accountID: UUID) throws {
        if let cookie, !cookie.isEmpty {
            try? CreditStore.save(
                CKCredential(url: CreditOAuthFetcher.creditURL,
                             cookie: cookie, session: nil),
                accountID: accountID)
            creditAccountIDs.insert(accountID)
        }
        _ = try applyCreditScore(score, accountID: accountID)
    }

    // 手动填信用分：游戏接口凭证微信不认给信用分授权用（真机 -29），
    // 分数在微信里看一眼填进来，带更新日期，低于100自动标记
    @MainActor
    func setManualCreditScore(_ score: Int, accountID: UUID) {
        _ = try? applyCreditScore(score, accountID: accountID)
    }

    // 清除信用分回到初始「未查信用分」：分数、更新日期、自动标记一起清
    @MainActor
    func clearCreditScore(accountID: UUID) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[a].creditScore = nil
        accounts[a].creditUpdatedAt = nil
        accounts[a].creditPlatform = nil
        accounts[a].lowCredit = nil
    }

    @MainActor
    private func applyCreditScore(_ score: Int, accountID: UUID) throws -> Int {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else {
            throw CreditError.noLink
        }
        accounts[a].creditScore = score
        accounts[a].creditUpdatedAt = Date()
        accounts[a].lowCredit = score < 100 ? true : nil
        return score
    }

    // 拉一个号的全部游戏并标出哪些已添加，供界面勾选；
    // 已添加的默认勾选（确认后更新时间），未添加的由用户勾选加入。
    // 同名/近似名去重，同一个已添加游戏只对应接口里最匹配的一条。
    @MainActor
    func fetchCKCandidates(accountID: UUID) async throws -> CKSyncFetchResult {
        // 游戏同步总时限 5 秒（2026-12-26 用户：接口过期转十几秒才报）：
        // QQ 路径多组合重试+网页兜底、微信路径主请求+抗魔请求串行，
        // 以前最长能转几十秒；现在 5 秒没回来直接报失败，不再干等
        let (fetched, dnfExactError) = try await withGameSyncTimeout {
            () async throws -> ([CKGame], String?) in
            if let credential = CKStore.load(accountID: accountID),
               credential.url.contains("gamecenter.qq.com"),
               let cookie = credential.cookie, cookie.contains("skey=") {
                return (try await QQGameFetcher.fetch(cookie: cookie), nil)
            } else if let credential = CKStore.load(accountID: accountID) {
                let r = try await CKFetcher.fetch(credential)
                return (r.games, r.dnfExactError)
            } else if let qq = QQCreditStore.load(accountID: accountID)
                        ?? CreditStore.load(accountID: accountID),
                      let cookie = qq.cookie, cookie.contains("skey=") {
                // 没微信接口但扫过 QQ 码：用 QQ 登录凭证拉 QQ 游戏时间
                return (try await QQGameFetcher.fetch(cookie: cookie), nil)
            } else {
                throw CKError.noCK
            }
        }
        let localGames = account(accountID)?.games ?? []

        // 接口同名游戏只留一条：优先有最近在玩时间、时间更新、带图标的
        var byName: [String: CKGame] = [:]
        for game in fetched {
            let key = CKParser.normalizedName(game.name)
            guard !key.isEmpty else { continue }
            if let old = byName[key] {
                let oldDate = old.lastPlayed ?? .distantPast
                let newDate = game.lastPlayed ?? .distantPast
                if newDate > oldDate || (newDate == oldDate && old.iconURL == nil && game.iconURL != nil) {
                    byName[key] = game
                }
            } else {
                byName[key] = game
            }
        }

        // 先给匹配度高的接口游戏分配已添加记录，避免近似名抢错
        let ranked = byName.values.map { game -> (game: CKGame, best: (id: UUID, score: Int)?) in
            let best = localGames.compactMap { local -> (id: UUID, score: Int)? in
                let score = CKParser.nameMatchScore(local.name, game.name)
                return score > 0 ? (local.id, score) : nil
            }.max { $0.score < $1.score }
            return (game, best)
        }.sorted { ($0.best?.score ?? 0) > ($1.best?.score ?? 0) }

        var usedLocalIDs = Set<UUID>()
        var candidates: [CKSyncCandidate] = []
        for item in ranked {
            var existingID: UUID?
            if let best = item.best, !usedLocalIDs.contains(best.id) {
                existingID = best.id
                usedLocalIDs.insert(best.id)
            }
            candidates.append(CKSyncCandidate(game: item.game, existingGameID: existingID))
        }
        // App 已添加但接口里查不到的，同步确认后标「没注册」（记录保留）。
        // 按名字匹配判断查到与否：同名重复记录也都算查到；
        // 接口一条都没返回时不标记，避免把 CK 失效误判成全部没注册。
        let foundLocalIDs = Set(localGames.filter { local in
            byName.values.contains { CKParser.namesMatch(local.name, $0.name) }
        }.map(\.id))
        let unregisteredIDs = byName.isEmpty
            ? Set<UUID>()
            : Set(localGames.map(\.id)).subtracting(foundLocalIDs)
        // 最近玩的排前面，没时间的排后面
        return CKSyncFetchResult(
            candidates: candidates.sorted {
                ($0.game.lastPlayed ?? .distantPast) > ($1.game.lastPlayed ?? .distantPast)
            },
            unregisteredGameIDs: unregisteredIDs,
            dnfExactError: dnfExactError)
    }

    // 确认勾选后一次落盘：已添加的更新时间/图标，未添加的加入这个号。
    // 取消勾选页不会走到这里，原数据不动。
    @MainActor
    func applyCKSelection(accountID: UUID,
                          selected: [CKSyncCandidate],
                          unregisteredGameIDs: Set<UUID> = [],
                          refreshReturnNotice: Bool = true)
        -> (updated: Int, added: Int, unregistered: Int) {
        guard let a = accounts.firstIndex(where: { $0.id == accountID }) else {
            return (0, 0, 0)
        }
        var account = accounts[a]
        var updated = 0
        var added = 0
        // 同步到的飞车登录日期先收集，落盘后给回归活动记天（同日只记一次）
        var returnLoginDates: [(game: GameItem, date: Date)] = []
        // 接口查不到的已添加游戏标没注册，查到的清除旧标记；
        // 勾选页取消不会走到这里，原数据不动
        for g in account.games.indices {
            account.games[g].notRegistered =
                unregisteredGameIDs.contains(account.games[g].id) ? true : nil
        }
        for candidate in selected {
            let game = candidate.game
            let existingIndex = candidate.existingGameID.flatMap { id in
                account.games.firstIndex { $0.id == id }
            } ?? account.games.firstIndex {
                CKParser.namesMatch($0.name, game.name)
            }
            if let g = existingIndex {
                if let playedAt = game.lastPlayed {
                    let newDate = min(playedAt, Date())
                    if account.games[g].isNoRecord
                        || abs(newDate.timeIntervalSince(account.games[g].lastLogin)) > 60 {
                        account.games[g].lastLogin = newDate
                        account.games[g].noRecord = nil
                        updated += 1
                    }
                    // 同步到哪天登录就记哪天活跃；时间没变（已是今天）也记，
                    // 打标签前同步过、打完标签再同步能补上今天
                    returnLoginDates.append((account.games[g], newDate))
                }
                if account.games[g].iconURL == nil, let icon = game.iconURL {
                    account.games[g].iconURL = icon
                }
                if let desc = game.scoreDesc {
                    account.games[g].scoreDesc = desc
                }
            } else {
                let item = GameItem(
                    name: game.name,
                    iconURL: game.iconURL,
                    lastLogin: min(game.lastPlayed ?? Date(), Date()),
                    scoreDesc: game.scoreDesc)
                account.games.append(item)
                if let playedAt = game.lastPlayed {
                    returnLoginDates.append((item, min(playedAt, Date())))
                }
                added += 1
            }
        }
        for entry in returnLoginDates {
            noteReturnActiveDay(account: &account, game: entry.game, loginDate: entry.date)
        }
        // 没变化不赋值：同步结果和本地一样时不触发整页发布+落盘
        if account != accounts[a] { accounts[a] = account }
        // 单号同步完成刷新回归通知；一键同步时由 syncAllCK 最后统一刷新一次
        if refreshReturnNotice { refreshReturnActivityNotice() }
        return (updated, added,
                account.games.filter(\.isNotRegistered).count)
    }

    // 一键/自动同步用：只更新已添加游戏，不弹窗、不加入新游戏；
    // 接口查不到的已添加游戏同样标没注册。
    // 确认是游戏接口失效（不是网络问题）时存一条失效通知
    @MainActor
    func syncCK(accountID: UUID, refreshReturnNotice: Bool = true) async throws
        -> (updated: Int, unregistered: Int, dnfExactError: String?) {
        do {
            return try await syncCKInner(accountID: accountID,
                                         refreshReturnNotice: refreshReturnNotice)
        } catch let error as CKError {
            if case .expired = error {
                addExpiredNotice(accountID: accountID, kind: "gameExpired")
            }
            // 同步失败也刷新回归通知：没登录的号照样列出来提醒
            if refreshReturnNotice { refreshReturnActivityNotice() }
            throw error
        }
    }

    @MainActor
    private func syncCKInner(accountID: UUID,
                             refreshReturnNotice: Bool = true) async throws
        -> (updated: Int, unregistered: Int, dnfExactError: String?) {
        let result = try await fetchCKCandidates(accountID: accountID)
        // 接口一条都没返回多半是 CK 失效，不清旧标记、也不标全部没注册
        guard !result.candidates.isEmpty else {
            throw CKError.expired("接口没返回游戏")
        }
        let applied = applyCKSelection(
            accountID: accountID,
            selected: result.candidates.filter { $0.existingGameID != nil },
            unregisteredGameIDs: result.unregisteredGameIDs,
            refreshReturnNotice: refreshReturnNotice)
        return (applied.updated, applied.unregistered, result.dnfExactError)
    }

    // 一键同步：有 CK 的号全部同步游戏时间，有信用分链接的号顺带查信用分；
    // 单个失败不影响其他号，信用分失败不影响游戏同步结果。
    // 5 个号同时同步（用户定，2026-12-24）：以前一个一个排队，
    // 一个号接口过期等超时，后面全部跟着等，转十几秒。
    // 落盘仍在主线程一个一个来（applyCKSelection 是 @MainActor），数据不会乱
    @MainActor
    func syncAllCK() async
        -> (okAccounts: Int, updatedGames: Int,
            unregisteredGames: Int, failedNames: [String],
            dnfExactErrors: [String]) {
        let targets = accounts.compactMap { account
            -> (id: UUID, name: String, game: Bool, credit: Bool)? in
            let game = hasGameSync(accountID: account.id)
            let credit = hasCreditCK(accountID: account.id)
            guard game || credit else { return nil }
            return (account.id, account.name, game, credit)
        }
        var ok = 0, updated = 0, unregistered = 0
        var failed: [String] = []
        var dnfExactErrors: [String] = []
        // 每批 5 个同时发请求，一批完再下一批，不一下全打过去
        for start in stride(from: 0, to: targets.count, by: 5) {
            let batch = Array(targets[start..<min(start + 5, targets.count)])
            let results = await withTaskGroup(
                of: (ok: Bool, updated: Int, unregistered: Int,
                     failed: String?, dnf: String?).self
            ) { group in
                for target in batch {
                    group.addTask { [self] in
                        var accountOK = false
                        var upd = 0, unreg = 0
                        var failedName: String?
                        var dnfError: String?
                        if target.game {
                            do {
                                let result = try await syncCK(accountID: target.id,
                                                          refreshReturnNotice: false)
                                upd = result.updated
                                unreg = result.unregistered
                                if let e = result.dnfExactError {
                                    dnfError = "\(target.name)：\(e)"
                                }
                                accountOK = true
                            } catch {
                                failedName = target.name
                            }
                        }
                        if target.credit {
                            if (try? await syncCredit(accountID: target.id)) != nil {
                                accountOK = true
                            }
                        }
                        return (accountOK, upd, unreg, failedName, dnfError)
                    }
                }
                var collected: [(ok: Bool, updated: Int, unregistered: Int,
                                 failed: String?, dnf: String?)] = []
                for await r in group { collected.append(r) }
                return collected
            }
            for r in results {
                if r.ok { ok += 1 }
                updated += r.updated
                unregistered += r.unregistered
                if let f = r.failed { failed.append(f) }
                if let d = r.dnf { dnfExactErrors.append(d) }
            }
        }
        // 一键同步全部完成后统一刷新一次回归通知，不逐个号刷
        refreshReturnActivityNotice()
        return (ok, updated, unregistered, failed, dnfExactErrors)
    }

    static func scaledJPEG(_ image: UIImage) -> Data? {
        let maxSide: CGFloat = 256
        let size = image.size
        guard size.width > maxSide || size.height > maxSide else {
            return image.jpegData(compressionQuality: 0.85)
        }
        let scale = maxSide / max(size.width, size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let scaled = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return scaled.jpegData(compressionQuality: 0.85)
    }
}

// MARK: - App Store 搜索（iTunes Search API）

struct AppStoreApp: Identifiable, Decodable {
    var trackId: Int
    var trackName: String
    var artistName: String?
    var artworkUrl100: String?
    var id: Int { trackId }
}
struct AppStoreResponse: Decodable { var results: [AppStoreApp] }

enum AppStoreSearch {
    static func search(_ keyword: String) async throws -> [AppStoreApp] {
        var comps = URLComponents(string: "https://itunes.apple.com/search")!
        comps.queryItems = [
            URLQueryItem(name: "term", value: keyword),
            URLQueryItem(name: "country", value: "cn"),
            URLQueryItem(name: "entity", value: "software"),
            URLQueryItem(name: "limit", value: "20")
        ]
        let (data, _) = try await URLSession.shared.data(from: comps.url!)
        return try JSONDecoder().decode(AppStoreResponse.self, from: data).results
    }
}

// MARK: - 图标 / 头像（真实图优先；游戏图标失败用首字块，账号没头像用平台 logo）

// 默认头像直接用 App Store 图标图（QQ 企鹅红围巾 / 微信绿双气泡），
// 180px JPEG 以 base64 嵌在代码里，不依赖 Assets、不联网。
// static 只解码一次缓存，列表滑动时行复用不反复解码。
struct DefaultAvatarView: View {
    var size: CGFloat = Tokens.avatarSize
    var platform: String? = nil
    private var isQQ: Bool { platform == "QQ" }

    private static let qqIcon: UIImage? = decode(qqIconBase64)
    private static let wechatIcon: UIImage? = decode(wechatIconBase64)

    private static func decode(_ base64: String) -> UIImage? {
        guard let data = Data(base64Encoded: base64) else { return nil }
        return UIImage(data: data)
    }

    var body: some View {
        Group {
            if let icon = isQQ ? Self.qqIcon : Self.wechatIcon {
                Image(uiImage: icon).resizable().scaledToFill()
            } else {
                Color.gray.opacity(0.25)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: isQQ ? size / 2
                                    : min(Tokens.radius, size * 0.28)))
        .accessibilityHidden(true)
    }

    private static let qqIconBase64 =
        "/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAQDAwMDAgQDAwMEBAQFBgoGBgUFBgwICQcKDgwPDg4MDQ0PERYTDxAVEQ0NExoTFRcY" +
        "GRkZDxIbHRsYHRYYGRj/2wBDAQQEBAYFBgsGBgsYEA0QGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgY" +
        "GBgYGBgYGBj/wAARCAC0ALQDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF" +
        "BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVW" +
        "V1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi" +
        "4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC" +
        "AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVm" +
        "Z2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq" +
        "8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD7+oopn+sP+x/P/wCtQAbyeEGfc9KXaT95z9BxTqKAG+Wndc/Xmjy4/wC4v5U6igBNi/3R" +
        "+VG1f7o/KlooATav90flRtX+6PypaTIoANi/3R+VJsX+6PypDIg43DNJ5qDqaAHbE/uj8qXYn91fypolQ9GBpwIPegBNif3F/KjY" +
        "n9xfyp1FADDFEesaH6gUnkQ/88k/AVJRQBH5CAfIXX6MaT98nQiQe/B/wqWigBqSK4OM5HUEYIp1Mkj3EMp2uOjD/PSiOTdlWG1x" +
        "1FAD6KKKAGPkkIO/X6U7PpTV5LMfXFGaAHZozSZozQAueKM0maM8UALmgsBTSwAya+W/2nf2n4/hzBc+DfBl5F/wkIQfbdQwJF0w" +
        "MMhFU8NcEEEA8ICGYEkAgHrPxR+PPw9+E8XkeIdUa41Zk3x6PYKJbp17My5AjU/3nKj0zXx149/b48ZXdxLb+E7DSfD8GflYp/aF" +
        "z+LNtiU+wVvqa+P/ABH4u1XxBqVzc3V3cObiQyzSTStJLO56vI5OXY+prnS9AHu2r/tWfGPVZ2km+IXicbjnFvdrar+CwquKyof2" +
        "kvi3BL5kXxC8YKc5z/bMzfoxIrxvfRvoA+nPDH7anxm0OZPtHittVhU8w6zZxXAP/A0COP8Avqvpj4Z/t2eEtelhsfH+lHw/M2F/" +
        "tKxdrmzz6uuPMiHvhwO5FfmYHqeC5khkEkUjIw6EHFAH7uaTrum6zpdvqWmX1te2dwgkgubaQSRyqejKwyCPpWkGBHFfkP8AAX9o" +
        "3xT8JPEMcUMkl9oM8gN7ozviOTPWSHPEcvuOG6MO4/UjwL470Hx14NsPE3hy/S8069j3xSDhgejI69VdTkFT0IoA7HNGaYrZGRTs" +
        "igBc0ZpuaXIoAXNRy8YlUcr1HqO4p+aM0AKGBGRyKKih/wBWUz9wlfw7fpiigByn9yvvzRkU0H91Hn+6KTNAD8iimZFGaAH5FGRT" +
        "M0jNhSaAPLfj/wDFiP4T/CW51a1eI63esbPSopOR5xUkysO6RqC59cKP4q/IbxZ4iu9f1ye5uLqa4DSvI00z7nmkYkvI57sxJJPv" +
        "X0r+2p8TZfE3xjv9HtLgtY6KDpFsqnjeCGuZB7l9qfSKvkhzQA6GGe7vIrW2ieaaVxHHGi5Z2JwAB3JJAr9I/hV+wB8PLL4fWs/x" +
        "TfUdV8R3MQkuIbS8a3gsmIz5abOXZehYkgkcADr8V/s0WFnqf7XXw9tb9FeH+2oZdrdCyZdf/HlWv0g/aj+MOv8Awr+FunzeGJlt" +
        "tU1W6eBb1olk+zRxxmR2RWypc/KoyCBknBwKAPg79qf9me4+Avimz1DRb241LwjqzslncXGDLbSqMmCUgAE4+ZWwNwDcZU58AsLG" +
        "71PVbbTdPt5Lm7upVgggjGWkdiFVQO5JIFfa/ij4sax8cv8AgnV47l8bGK61nwtqenz29/5SxmZZZQqllUBd4VpVJAGQRxnNeIfs" +
        "gaXZ6t+2l4HgvlVoobma7VW6b4reSRD+DKp/CgD7B+GX/BP74b6d4Ctz8TZdR1nxHPGHuRaXjW9vaMR9yPZy+3oWYkEjgAV8n/tR" +
        "/s43PwD8cWcml3lxqPhXV950+6uAPNhdMb4JSAAWAIIYAbgemQa+0tY/aj8aa9q1+vwV+EeqeMtF06ZrebWykphndeG8pUHI9Mks" +
        "Rg7RkV5z+0v46l+Lv7ALeLNd8Gah4Y1LT/EkEC2l+rAmQBkZ4iyqxQh2HIBypHOM0Afn3G5ByDzX1H+yL8cJ/AfxGi8L6zelfD2u" +
        "TLFJ5jfLa3Jwscw9A3CP7FT/AA18rqavWMxiuVbJAPBxQB+6thdiWIZ6960M5rwL9mv4kSfED4GaLq15P5uo26mwvmJ5aaLA3n/e" +
        "XY3/AAI17xG4ZBQBNkUZFMzRmgB+aMimZozQBUuZjFcEKcZAP9P6UVDqAY3KkY+5/U0UAaL8KgHpTc0shOF+lMyaAHZozTcmjJoA" +
        "dmsTxf4gh8K+BNZ8S3BHlaZYzXrA9/LQsB+JAH41s5rxn9qXVTpv7L3iNFba16bew49JZ0Df+OhqAPyl8c6lc6j4nlku5TJPy8zE" +
        "5LSuS7n8WY1yb1qazObnW7ucnO+Vj+tZbdaANfwf4mvvBnxA0TxbpmPtmk30N9ECcBmjcNtPscYP1r9Ytd0f4eftU/AGxuLPUZjp" +
        "10y3dreWZVp9PuNpVo3U5G4BmRkbqOR2Nfm54K/Zt+Lnjm0jvtP8NnT7CUBku9UkFujA9wp+Yj8K908Gfsk+N/DO+T/hdM3h1pgB" +
        "PHoDzKX9iwdc/iK8DG8UZVg241q6uui1/K530csxVbWEH+RB+0rB4E+BnwGi+AXg3U5dT1vWNQj1XX7qcr5ixxD90jqvCZO0qnUB" +
        "ST94V81fCfx1L8NPjX4a8dRRNMNKvknliXrJEcrIg9yjMPxr60X9jL4ezXD3Or+PvE1/cSMXklCxgux5JJKkk/U1LL+xj8J2TEfi" +
        "nxRGcdS0R/8AadeO/ELJk7c7/wDAWdi4fxjV+U+1fCGreGdb8E6dq3gh7KfQbqPzrN9PjVIiGO44VQArZJ3DAIbOea+JP2+vjHpe" +
        "sDSvhJoWoJeS2N1/aGsSRSb1ilClYoCR/EA7sw7ZUdcgSw/sqz6FptxZeB/jh4p0SCfmS3VmjjkOMfMI3QH8q8l8R/sZ/EuwElzo" +
        "er6Lr68ttSZoJW/B+M/8Cruw3GmTYh2jXSfmmvxat+JhUyXGU9XA+cR1qaM1p+J/CHijwVrP9l+KtDvNKusbljuUwHHqrdGHuCay" +
        "4zX01OrCrFTg009mtUebKEoPlkrM+2f2E/Fzw6/4i8Jyy/u7m3j1GFSf4428t8fVXT/vmv0GsZd8CnPavyf/AGS9XfS/2lNAQMQt" +
        "359k3uHiYj/x5Fr9UdGl32ynPUVZJt5ozTM8UuaAHZozTc0ZoAr3QBlXp93+popLn/WL/u/1ooAtSn7v+7TM06U8r/uio80AOzRm" +
        "m5ozQA7NfOf7Zlw0X7PdvED/AK3WrYH/AICkrfzAr6KzXzn+1/bvqnwg03SLTa97JqqzxxZwWRIpA5/Dev50pSUVdm2Hw1XE1FRo" +
        "xcpPZLdn5X3PNw5PdjVXe0cqyIcMpDA+hFdTq/gfxfpszm68PXwXJ+ZE3j81zXMz29xbsVnt5oiO0iFf51KnGWzubYjAYnDO1enK" +
        "PqmvzPrfwB+2DBdWFvpXxEtpbaaNRGNRtFLROBxl4xyp+mR7CvetB+IfhXxLarPoeu2F+h/595lLD6r1H4ivzFOM9afDNNbzCaCW" +
        "SKRejxsVI/EV8Dmvh3gMXJ1KDdNv5r7un328j2MHxHiKKUai5l9zP1TGqW7f8tcfWl/tK3A/1or80bD4k+P9MjCWXjDWY1HRTdM4" +
        "H4Nmrknxe+JsybH8aarj/ZkCn8wK+Zl4X4i/u1o29GeouKqdtYP8D9HZ9cs7eJpJZ0RByWdgAPxrzPxf+0Z8OvCUcinWV1K9TOLT" +
        "TcStn0LA7V/E18F6l4i8Q6yT/a2t6jfA9ri4eQfkTisyvWwHhlhqclLFVXLySt+Ov6HJiOKKslalC3m9T0v4v/GTWfi1rNrLeWcN" +
        "jp9jvFpaod7DdjLO56k7R0wB+tedxColUswABJ9BzWtY6JrN8wWy0m9nJ6eXCx/pX6NhMLQwVGNChFRhHZHzsliMZUcrOUn2V/yP" +
        "SP2frhrb9oPwhKp6avbj/vo7T/Ov1t0B/wDRkHtX5V/BzwV4l0X4qeHNe1rTXsLC11O3mlknYAhQ4ycda/Urw9KDAozXRGcZfC7j" +
        "xWXYrCKLxFNw5trpq/3nWA8UZpinKilzVnGOzRmm5ozQBFccyL9P60Us/wB9fp/WigCaY/Mv+6Ki3U+c/Mv+6KioAduozTc0UADv" +
        "hCa+Nv2hvF51fx9d2tvLmCwH9nw4PG4HdMw/4Fhf+AV9P/EXxfbeBvhprHii5PFlAWiUDJeViEjUDuS7LX5z6n8QPDWsaq0UuvW6" +
        "XEZKuk7bCzk5Zsngkkk/jXn5i5uHLFH6X4ZwwdPHyxWLqRi4q0U2k23u16LT5l1NSvI+FuZMehOaV78zjFzbWlwP+msINVYfKukD" +
        "208U6nvG4YfpUws5iMiMkeorwLSR/RKrYesr6NFWbTPDN1k3fhbS5Se4iwapSeD/AABMcyeErdT/ANM3K1pmFlpVic+tWqtRbSZx" +
        "1cny6trUoRfrFf5GG3gD4cscnw7Kv+7Of8aQfD74cD/mATn/ALeDW/8AZ39DR9nf0NV9Yq/zP7zlfDWTv/mGh/4Cv8jFTwN8Oo/u" +
        "+F9/+/OTVuLw54It/wDUeD9PyO8g3VofZpP7ppfssp/hak61R7yZrTyLKqWsMPBf9ur/ACGwtplrj7Hoel2+OhWAGrB1i9AxHMsQ" +
        "9I0C/wAqh+xTHpEx/Co2tpFzlcY657VD5mehCOGoq0UkTLdzSygzTSODwdzZr7N+DXiw694GsZppd1zCv2afPUunGfxG0/jXw5da" +
        "zomm5N/rFlb46hpRn8utetfs4/Fbw9cfEeTwnY6i8/2+MyRnyyqGWMZwCe5TP/fNejl3PCe2jPy/xNlgMZgVy1Y+1pu6V1dp6NW/" +
        "H5H3fBIGjBFSZrL0u48y2U57VpV7p/PrHZ96Mmm5ozQIJuWX/dopZOdv0ooAWU/Mv+6KjpZTyv8AuimUAOzSE4FJmmuTtwOp4FAH" +
        "yf8Atq+OhpvhnSvCcE2CQ2q3Sg9QuY4FP1cyN/wAV+b92pmleRjlmJJr6O/ar8aHxP8AGDW5opt8BuzaQYPHk2/7oY+riRv+BV86" +
        "OM0DTsJo1teXGv2VjZzyxSXFxHCrRMVOWYL2+tfrl8X/AIceDNF+Fv8AaGleGdMtL+3mtYVureARuR5gVskYzkdc+tflh8OLdZ/j" +
        "P4QgcfLJrlihz6G4jFfr/wDGxd3wkuV/6e7b/wBHCsa8U4Suuh7vD2Kq08xoKEmk5RvZ+aPhG7s8XswC8bz/ADqSysQ93GrLkE1t" +
        "3VmTezYH8Z/nU9jZ4vIzjuK+b5dT+o/rXu7ntnhD4B+HfEvgbS9buNWv7ea7h8x4444yqncRxkZ7Vur+zF4Z6nX9TP0hi/wr0D4X" +
        "AL8KtCX0tv8A2Zq7pQMV7tPC0nFNxP55zTi7NqOLq04V2kpSS27vyPDov2Z/B6/6zV9Yf6eUv/slaVv+zn8PoiPNTVp/Z7vb/wCg" +
        "qK9hwKUYzWqwtJfZR5VTi7Np74iXydvyPNrP4FfDK3IP/CKwXB9bqaWX9C2K+Rf+Cg3grSPC2ieAb/wxpttpMEkl5a3EVinkrIcR" +
        "Ohbb94j5+tfoSgGK+Mv+CjUCv8GvB8/8Sa4yD6G2kP8A7KK0jShHZHlYjNcXiP41WUvWTf6n5sLExbJ6123w41668J+O9N16zYie" +
        "xuY7pBn7205K/iMj8a5YJjtVuylMF3HIOxq7HC5s/ZnwjrFrquiWmo2Uge2uoUnhYHqjqGX9CK65TkV8x/so+LjrnwQsrGWXdPpM" +
        "zWLZPPl/fj/8dbH/AAGvpaB90QNMgnzRmm0ZoAlk/h/3aKGGVT/dooAic52/7o/lTc80jHIX6CkyKAHZrB8Z64vhvwBrevscfYLG" +
        "a6H+8iEr+uK3M15Z+0PeNa/s7+IwpIM6Q2x+jzxqf0zQB+W/ju6kufFTxSOXaFFRj6t1Y/iSaxv7Euzp7XQTKKu4j0HrXR2+iX/i" +
        "f4gy29nbSXM9xdeVFEgyZHLYAFfQHxV+FcXgb4K6BbQIklyzXEd9coOJJnjVwAf7o8sqvsM96APmrwHOtl8WfCt4xCrDrNlIT6AX" +
        "CGv2B+MUFxcfCy7S3tpp2S4t5CkKF22iUEnA54r8ZfMltLlbmLIlgcSp/vKcj9QK/bvw7rcPiXwNoniO1fdDqVhDeIyntJGH/wDZ" +
        "qmceaLR1YLEvC4iFdK/K07ejufF0mlSi4dpYmjJYnbIpUj86lg0/ZMrZU4PY19n3Fusp+dQ3+8M1UFhAGyIYx9EFed/Z/mfpkfEh" +
        "21of+Tf8AwfhsGj+GmiqylSLYcEY/iNdurcVQijCVYDYr0YR5UkfmuOxH1ivOta3M2/vdyxvpweq2+nK3NUcZdR818af8FF7hR8J" +
        "/BdmSN0utSSAeoW2Yf8As4r7FRq+B/8Agor4hSfxj4G8Jo43Wlnc6jKo7ea6xpn8InoA+KrSyku5xFEOTTrywnsJwky4JGQfUV0P" +
        "gbS5tU8W2djApMlxcRwKB6s4X+te8/tFfB86PfnxHpFrjTL6Q8IOLec8lPZX5ZffcPSgDe/Yt8RND4n1jQnk+W6tEuUXP8cT7T/4" +
        "7J+lfe2nS74BzX5l/sr3U1h8edKgOVMq3Fuw+sTH+aiv0o0eQtbrz2oA26KbmjNAFk/cT/dooP3E/wB2igCoDujQ+qj+VGajjP8A" +
        "o8f+6KXNAD81518bfDmpeKvgnrmj6Pbm51Bo457eAEAyvHIr7BnjJCkD3r0PNRyIHGCM0AfKvwO+AcvglP8AhJPE1un9vzg+Xb5D" +
        "CyRuuSODI3QkdBwOpr0r4q+AH8WfBvVdKtId99Ggu7Rcfelj+YL/AMCG5f8AgVerCyTfnbUkkA8rA4PtQB+M3iTTTp+tyqFIjc70" +
        "yMcGv0h/Yi+IkXjD9mqPwpcThtV8KymyZCfma2Yl4W+mCyf9s68F/ao+Cz6N4gl8U6Pa40rUJS52Lxa3Dcsh9Fc5ZffcPSvFvgX8" +
        "WNV+B3xptPE0cUs2nSD7JqtinWe3YjOB/fQgMvuCP4jQB+t7HPNRGquia9ovivwtY+JvDeoQ6hpOoRCe3uYTlWU/yI6EHkEEHkVa" +
        "YUAJuo3U2igB+6nqaiAOalQEnAFAFiIgcswCjkk9AK/In9or4hR/FH9pLxJ4os5fN01ZhYaew6Nbw/IrD2Y73/4HX2h+2H8fbbwL" +
        "4GuPhn4Xvg3inWYNl7JC3zadaOMMSR0kkGVUdQpLf3c/n/4X8N32va3bWNjaSTyzSLFDDGOXY9AP88CgD2f9lzwNJrHxMg1ieEm1" +
        "0pftTMRwZTlYl/PLf8Br7tv/AAlpfiTwldaJrFotzZXcRjljPGR2IPYg4IPYgGuG+Dnw4t/Avgq20lAkl25868nUcSSkcgf7KjCj" +
        "2Ge9e22luEgAxQB8eeAv2ffE/gX9pmHUnh+06DbJLPFqSlQJCUKKjLnKyfNyMY4JBr660mMxwqDVqSzRmztqaKIRjigCxmlpmRS5" +
        "oAsyPtCD/Z/qaKZOpJTABwoooAqRnCFf7rEfrTs0wnbOfRxkfUf/AFv5UZNAD80ZplGaAH5pCcim5qnqTzrZ/uEkbkbhH97b3x+l" +
        "YYqv9Xoyq2bsr2W7LpQ9pNRvuZXibTdI1vSLrRdTtY763uIzHNbMu4Mp9fT65BHUV8FfG79nm+8L3k2raJm/0gksJEYSTWo/uzAd" +
        "R/tjj1wev2pqEmpT5jJMEQ6RKpUD6+tZDWMpzkr+dflGI4+zCOITjRSguj3fz7/1Y+so8P0ZU/enr/X9fqfDHwZ+PHj74C6y9vZx" +
        "/wBq+HLmTzLvRrhyI2J6yRNz5cmO4BDdweo+8/h1+0r8IPiXbxR6d4mg0fVXA3aTrLLbTBvRSx2SfVWP0FeS+MPgF4P8UtJcww/2" +
        "RevkmW0A8tz6tGePyxXiXiL9lXxTbu7aW2napFnIEUvlP/3w/H/jxr7bLeLsBjYrmfJLtLT8dvxPGxWTYig9FzLuv8tz9IliaSMP" +
        "GN6HkMnIP40ot5SeI2/Kvy9tPht8cfCh8vRX8aaYi9Bp91ME/ARvirUmlftHahGbe48QfEiZD8pRrq6Ax/30K+ijiKU480ZJr1R5" +
        "jpzi7NO5+kPiHxP4X8H6a+oeK/Eel6LaoMmS/uUiz9AxyT7AGvk/4w/tv6db2dx4f+C9rJe3rgxt4hvISsUXvBE3Lt6M4Cj0avBr" +
        "T9nj4ka7fC61PS7sysebjVbpQ31yzFq9P8Lfss21q6TeJNZibHJt9PHX6yOP5LXl43iHAYNN1Kib7LV/h+p10MuxFZ2jH79PzPm7" +
        "RvCvirx94xeWVb3V9Wv5TPNJIxklldjlnkc9B6sTgV9qfCD4I2Hw/s01G9MF9rMibXnhO5LZT1SPv9Wxz7Dr1nh7wZo3hfTfsOg6" +
        "dbWUR++U5aQ+rMeWP1NbsFpcxOGik2n1U1+e47j/ABkq6+qUrQXfVv17ei+8+io8O0VT/ezvLy2R3Gj2sSQK6FWHqDW+mAOK4rR5" +
        "NSS9jJQlScSNtIBHvXYRuSK++yHOZZnQ9rOm4PbX9D57H4L6rPlUronzRmmZozXvHAPzSry4FR1YtVzIXIyF7epoA0oYFkVi3Y4H" +
        "4AUU7zobdFikkAbGTRQBhMu9NucHqD6GkViwIIww6j/Pal79aRlD4IO1x0NOwC5oyabvwcSjYfX+E/jTsGgBKRhkU7FFDSYFV4N3" +
        "WojZqeq/pV7A9aMVzSwsJO7RoqskZjafG3VR+VVpNGjb+EVuYFGKSwsFsN1ZM5ltAQn7tM/4R9fSupwO4owPStVSsTznML4fQH7v" +
        "6VZj0SNT90VvYGOlGBUyoKW41UaMuPTY1/hH5VKLRR0FX8CjArP6pDsV7aRVW3wc1YRdop/FHetoUlHYiU2xO1LShWboDU6WrnBk" +
        "+UenrWpBFHG0rhVFacCRww+a5xGnIP8AePr/AIUJBHDDum+SMdj1b6/4VRu7trl8D5Y1+6tICOaUzztI45Pb0FFR80U7AHakoopg" +
        "OBz8p5HvSCFedhZP908flRRUgVZbiWJsAhv94f4VGL6Uvgon5H/GiigCYXLkZ2rThO391aKKoB4mJ/hWniU5+4tFFSA4SZH3Epwf" +
        "/YWiigB4YZ+4tOBX/nmlFFADhs/55rSgJ/zzSiigBruqdIk/HNCTZx+7jH4UUUAX7eFZE3FmHsuBT5dttbNLEi7h3PNFFAGPJNJO" +
        "26ViT2HYVHRRVAJRRRQB/9k="
    private static let wechatIconBase64 =
        "/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAQDAwMDAgQDAwMEBAQFBgoGBgUFBgwICQcKDgwPDg4MDQ0PERYTDxAVEQ0NExoTFRcY" +
        "GRkZDxIbHRsYHRYYGRj/2wBDAQQEBAYFBgsGBgsYEA0QGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgYGBgY" +
        "GBgYGBgYGBj/wAARCAC0ALQDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUF" +
        "BAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVW" +
        "V1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi" +
        "4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAEC" +
        "AxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVm" +
        "Z2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq" +
        "8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDpc0ZpoNGa+XP4ysOyKM03NGaAsOzRmm5ozQFh2aM0maTPNAWHZozTc0ZoCw7NGabmjPrQ" +
        "Fh2aM03PNGeKAsOzRmm5ozQFh2aM03JozQFh2aM03NLmgLC5ozTc8UZoCw7IopvNFAWG5ozSUUGlhc0ZpKKAsLmjNJRQFhc0ZpKK" +
        "AsLmjNJRQFhc0ZpKKAsLmjNJRQFhc0ZpKKAsLmjNJRQFhc0ZpKKAsLmjNJRQFhc0UlFAWGZozSUVRdhc0ZpKKAsLmjPtVvStK1HW" +
        "9Wi03SrSS6upThY4xz7knsB3J4r33wZ8EtI0uOO98TlNTveG+z/8sIz6Y/jP149q2o4edV+7sfQ5Dwvjs6nbDxtFbyeiX+b8keHa" +
        "L4X8Q+IpNui6PdXgzgyIuIx9XOFH5132m/AbxVdIH1C/06wB/h3NMw/IAfrX0RDBFbwLDBEkUaDCoihVUewHSpK9GGAgvidz9ay/" +
        "wvy2jFPFTlUl/wCAr7lr+J4lD+z1DsHn+KZN3fy7QAfq1Nn/AGek2E23ilt3pLaDH6NXt9FbfU6P8v5nt/6hZFa31f8A8ml/8kfN" +
        "+p/ArxfaKXsLjT9RA/hRzE5/Bhj9a4DV9B1rQLjydZ0u6snPA85MK30bofwNfZ9QXdnaX9o9re20NxA4w0UqBlb6g1jPL4P4XY8H" +
        "MfC7L60W8HOVOXn7y/z/ABPiXPtRmve/GvwOtLiKTUPB7C2nHzGwkb92/wDuMfun2PH0rwm8s7rT7+WyvbeS3uIWKSRSrtZT6EV5" +
        "tWhOk7SPyTPOG8bktTkxUdHtJaxfz/R2ZFmjNJRWR4Vhc0Z9qSjIoCwuaM0lFAWFzRmkooCwuaKSigLDaKbmjPvQXYdVvTNNvdY1" +
        "i30vToDNdXDiOOMdz7+gHUnsBVLPvXvvwH8JJDpU/i67jBmuC0FpuH3YwcMw+pGPovvW1Ck6s1E97hvJJ5zj4YVO0d5PtFb/AOS8" +
        "2d54D8Cab4J0IQQhZr+YA3N3jmQ/3R6IOw/E811uKKD0r3oxUVZH9OYPB0cHRjh8PHlhHRJBRXzL8VvHeu6h45v9Ftb+4tNPsZTA" +
        "sMEhTzGX7zMRyec4HQCtX4L+OdbPjKHwzqN9Pe2d0j+UJ3LtC6qW4J5wQCMfSuZYyDqezsfG0uPsHUzT+zVB/FyqXTmvbbtfS/4H" +
        "0LRRQeldZ92FFfMvxW8ea7qHjm/0a1v7iz0+xlMCwwSGPzGX7zMRyec4HQAVqfBjx1rZ8YxeGNRvZ7yzukfyvPcu0LqpbgnnBAIx" +
        "9K5FjIOp7Ox8JS4+wdTNP7NUH8XKpdOa9tu19L/gfQ1cD8SvhzaeMtJa6s0jh1mBP3E3QSgf8s39vQ9j7ZrvqK6ZwU1yyPrswy+h" +
        "mFCWGxMbxl/V12a6M+H54JrW6ltrmJ4pomKSRuMFWBwQR65qOvZPjx4TSy1O28WWcW2O7PkXYUcCQD5X/EAg/wC6PWvGc+9eBWpu" +
        "nNxZ/MGe5PUynG1MJPXl2fdPZ/11HUU3PvRn3rI8iw6im596M+9AWHUU3PvRn3oCw6im596KAsNopuTS5NBdhQGJwoyx4H1r7U8O" +
        "aXHovhPTtKjUKttbRxH6hRk/nk18Y2TAapal/uiZM59Nwr7hFenly+Jn694VUI3xNXquVfJ3f6IWiiivTP2I8a+I3wau/EHiObX/" +
        "AA5d20c9xhri2uCVUtjG5WAPXuCPfNX/AIZfCabwjqra5rd1BPqGwxwxW+SkIPU7iBliOOmAM9c16tRWCw1NT57anzMOEcshj/7R" +
        "jT/eXvvpfvbv+uoUHpRRW59MeNfEb4N3fiDxFLr/AIcuraOa4w1xbXJKqz4xuVgD1xyCOvNX/hl8JpfCOqtrut3UE+oBDHDFb5KQ" +
        "g9SWIGWI46YAz1zXqcskcMLSyuqRoCzOxwFA6knsK8j8S/GjzdT/ALC8Aaa2s37HaLjYWjz/ALCjl/qcD61yTp0acvaPc+GzDKMi" +
        "yrGf2pXVqjd0tXeXeMVu/wAE9dD11nVELuwVRySTgCue1Dx74M0xyl74m0yNx1QTh2H4Lk15hF8MfiH4zcXfjnxRJaRNz9jjPmFf" +
        "bYuEX9a6bT/gV4Gs0UXMd/fMOpmuCgP4Jiq9pVl8Mbep2rNM5xeuEwihHo6krP8A8Bjdr5sofEDx54A8SfDvVNIt/EEEty8W+BfK" +
        "k5kUhlAJXHJGPxr5yr6y/wCFR/DsLt/4RmA+5mlz/wChVmX3wO8B3at5FreWLHo1vcscfg2RXNXw1Wq+Z2PkOJOEM6zmrHEVXS5o" +
        "q3uuSur36rzPmCivZNf/AGf9Wto3m8OatFfAci3ul8p/oGHyn8cV5NqukapompNYavYz2VyvWOZcEj1HYj3HFcFSjOn8SPzLNOH8" +
        "flb/ANrpOK77r71p+pUopuTRk1kePYdRTc0ZNAWHUU3JooCwmaM03NGRTLsOye3B7H3r7S8KavHr3gnS9XjbcLi2R29mxhh+BBFf" +
        "FeRXu3wD8YoI5/Bt7KA2WuLIsevd0H/oQ/4FXbgaijPlfU/Q/DjNI4TMJYao7KqrL/Etvvu162Pd6KKK9g/egooooAKZLLHDC8sr" +
        "qiICzMxwFA5JJp9eRfG3xJdraWPgfRtzX+rMBKqHkxltqp/wJuvsp9azqVFTi5M83N8yhluEniZq9tl3b0S+bMDW9c174xeLZPDH" +
        "heVrXw7bsDc3RBAkGfvv6g4+VO/U+3rXhPwXoXg7ShaaRagSMP311JzLMfVm9PYcCk8E+E7Lwd4St9ItgrSgb7icDmaU/eb6dh6A" +
        "Cuj6CopUre/PWR5mS5LKlL6/jvexE930iv5Y9kvxCivIfiN8ZZ/CviV9A0Owt7m5gVTcTXJJRSRkKqqRk4Iyc966L4afEaPx7pty" +
        "s9otpqNoV86JGLIytnDLnnHBGD0pqvBz5E9ToocS5fWxzy6nUvVV9LO11uk9ro7yiiuR+Ifjm38CeGVv2t/tV1PJ5NvAW2hmxklj" +
        "2AH9BWkpKKu9j1MXi6WDoyxFeVoRV2zrqx/EXhjRfFOkNp2tWSXEXJRujxH+8jdQa8r8D/HK71vxbbaL4g021gW8kEUM9qWGxz90" +
        "MGJyCeMivbKiFSFaN1qjz8uzPA55hpSovnhs01+DTPkX4gfD/UvAurqsha502dj9muwuM/7DjswH4HqO4HHZr7W8RaBp/ibw5daN" +
        "qcQeCdcZA5Ruzr6EHmvjjXdHu/D/AIkvNFvwBcWspjYjo3ow9iCD+NeVi8P7J3jsz8U414WWT11Ww/8ABnt/dfb07fPsUM0ZpuRS" +
        "5Fclj4awuaKSiiwWGZozTcilyKdjSwuans7260/UIb6yneC4gcSRSocFGByCKr5FGRQtBxbi1KLs0fWfw2+JNh420lYJ2jt9ZhT/" +
        "AEi2zgP/ANNE9VPcdvyNd7mvhWzvbrT7+K+sbmW2uYW3xzRMVZD6g19m+DL/AFHVfAGj6lqyqL24tEll2jbkkZzjtkYOPevYwuId" +
        "Vcst0fvfBPFNTN6bw2IX7yC+Lo1tr2f57m7RRRXYfehXhnh9P+Ep/ax1fUJwHh0hXWIHkAoBEv6lzXuRrw/4Rgw/G/xvbzf67zJD" +
        "z1wLhs/zFc9fWUF5nyvEK9pi8BRl8LqXfrGLa/E9xo7UUV0H1R4b8UPhBrmu+L5fEPhswT/awvn20sgjZXAC7lJ4IIA49a6j4S/D" +
        "m88E6feXmrTRPqF7tVo4TuWJFyQM9ySST26V6VRWEcPBT9otz5zD8K5fQzCWZQi/aO730Te7S7vX7wrhvij4Fl8c+FYrayuI4b+0" +
        "kM0BlzsfIwUJHTI7+oFdzRWs4KacWexjsFSx1CeGrq8ZKzPn3wD8FvEVl4zs9W8SC2tbaylE6xRzCR5nU5UccBc4Jzzx0r6CoxRU" +
        "UqMaStE4clyLC5PRdHCp2bu23dsK+c/2hdIS18W6ZrMaAfbbdopCO7RkYP8A3ywH4V9GV4b+0c6DTPD0ZPzmadh9Nqj+orLGJOkz" +
        "yOPKMamS1nL7PK168yX5NngWaM0mRRkV4tj+drC5opMiigLDM0ZpMijPvQVYXNGTikyKM+9AWLmlWR1TXbLTAwU3U8cG4nAG5guf" +
        "1r608U/EHwp4C01LO7uRJcxxhIdPtsNLgDAz2UcDk4/Gvj/OOQaV5GkkZ3dmZjksxyT9TXRRxDpJ8q1Z9RkHE1TJaNaOHpp1J295" +
        "9Er9Ou/c9E8S/GfxnruobrC+fRrRTmOCzbDf8DcjLH8h7VJpnxy8faeipPeWmoKv/P3bjd/30hWvNs0ZFR7epe/Mzj/1kzX2rrfW" +
        "Jcz83b7tvwPaYv2jNdVf3/hvTnPqkzp+hBrH8BeOUf8AaD/t65t47GHWHaCaNXLKjOBg5Pq6r+Zry7IoDEEFWII5BBwRVfWajacn" +
        "ex0vivMqlWlUxFTnVOSkk0t15pdVofenWivO/hP8QYfGXhhbW8mUazZIEuEJwZV6CUex7+h+or0SvbhNTSkj+hsBjqOPw8MTQd4y" +
        "V/8AgPzXUKKKKo7AooooAKKKKADOK+X/AI86/HqnxHj0uBw0WmQeUxB481zub8htH4Gvb/iL46svA3hV7xmSTUJwUs7Ynl3/ALxH" +
        "91epP0HevkC5up7y9mu7qVpZ5naSSRuSzE5JP4mvPx1VJezR+WeJGdwjRjltN3lJpy8ktl83r8vMZmjNJkUmRXln43Ydk0Umfeig" +
        "LDaKbkUZoNLDqKbkUZ96AsOopuRRkUBYdRTc+9GaAsOopuaM0BYv6Tq2o6FrEGq6TdyWt3A25JU7eoI7g9CDwa+lfAXxq0PxJDFp" +
        "+vPFpOq8L87YgnP+wx+6f9k/gTXy3kUmRW9GvKk9Nj6HIeJMXk070XeD3i9n/k/P77n3wGBAIIIPIpa+MfDnxI8ZeFkWHStbm+zL" +
        "0tbn99EPoG+7+BFeh6d+0hq8ShdV8NWdwQOXtp2iz+BDfzr0YY6m99D9VwPiJlleK9vem/NXX3r/ACR9F0V4WP2k9O25PhO73en2" +
        "pMf+g1mah+0jqDqRpfhe2hPZrm5aT9FA/nVvF0l1PRqcb5LBX9vf0Uv8j6HrmfHvi1fBXgi5137I13IjLFHEDtBdjgbj2HrXhei/" +
        "tCeKLbV/M1yzsr6yc/NFBH5Lxj/ZOTn6H8xXqOseIfDPxP8AhFrdrouoRyTfZGlNvL8ksLp867lPQZUcjI96FiI1IvkepNLinC5p" +
        "hascvqWrKL5U1Z3to0tn+PmfM/iLxHq/inXpdX1q6M9w/AA4WNeyoOyj/wDXzWVTAwIB9eaXIrxW23dn8/Vqs603UqSvJ6tvdjqK" +
        "bkUZpGdh1FNz70UBYbRTc0Uy7DqKbRQFh1FNooCw6im0UBYdRTc0ZoCw6im5ooCw6im96KAsOopuaM0BYdSqzKcqxUkEEg44PUUy" +
        "jNA1oOoptFArDqKbnmigLDqKbRQFhM0ZpuRRmmXYdk0ZpuaM0BYdk0ZpuRRmgLDsmjNNyKM0BYdk0ZNNyKM0BYdk0ZpuaMigLDs0" +
        "ZNNyKM0BYdk0ZNNyKM0BYdmjNNyKMigLDs0ZNNzRmgLDsmkyaTNGRQFh2TRTciigLDc0ZNFFBQZozRRQMM0ZoooAM0ZNFFAgzRmi" +
        "igYZNGaKKADNGaKKBBk0ZoooGGaM0UUCDJozxRRQAZoyaKKBhmiiigD/2Q=="
}

struct InitialBadge: View {
    var name: String
    var size: CGFloat
    static let palette: [Color] = [
        Color(red: 0.16, green: 0.16, blue: 0.17), Color(red: 0.35, green: 0.35, blue: 0.37),
        Color(red: 0.25, green: 0.30, blue: 0.34), Color(red: 0.38, green: 0.33, blue: 0.30),
        Color(red: 0.30, green: 0.36, blue: 0.32), Color(red: 0.42, green: 0.42, blue: 0.44)
    ]
    var color: Color {
        var h = 0
        for u in name.unicodeScalars { h = (h &* 31 &+ Int(u.value)) & 0x7fffffff }
        return Self.palette[h % Self.palette.count]
    }
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: min(Tokens.radius, size * 0.28)).fill(color)
            Text(String(name.prefix(1)))
                .font(.system(size: size * 0.44, weight: .semibold)).foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

// 图片缓存：内存 NSCache + 磁盘缓存，解码时按显示尺寸缩小（最大192px），
// 滑动时行复用直接命中缓存，不再反复下载/解码原图（AsyncImage 无缓存是卡顿主因）
enum ImageCache {
    static let memory: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 300
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()
    // 同一图标被多行同时要时只下载/解码一次，其余等同一个任务
    private static let inFlightLock = NSLock()
    private static var inFlight: [String: Task<UIImage?, Never>] = [:]
    static let maxPixel: CGFloat = 192

    static func downsampled(data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return UIImage(cgImage: cg)
    }

    static func localImage(fileURL: URL, key: String) -> UIImage? {
        if let hit = memory.object(forKey: key as NSString) { return hit }
        guard let data = try? Data(contentsOf: fileURL),
              let image = downsampled(data: data) else { return nil }
        memory.setObject(image, forKey: key as NSString,
                         cost: Int(image.size.width * image.size.height * 4))
        return image
    }

    // 头像异步版：读盘+解码放后台，不在列表行渲染时同步做
    static func localImageAsync(fileURL: URL, key: String) async -> UIImage? {
        if let hit = memory.object(forKey: key as NSString) { return hit }
        return await Task.detached(priority: .userInitiated) {
            localImage(fileURL: fileURL, key: key)
        }.value
    }

    // 启动后后台预热：头像和已缓存的游戏图标先解码进内存，
    // 第一次滑动就不现读盘现解码
    static func prewarm(avatars: [(fileURL: URL, key: String)], iconURLs: [URL]) {
        Task.detached(priority: .utility) {
            for avatar in avatars {
                _ = localImage(fileURL: avatar.fileURL, key: avatar.key)
            }
            for url in iconURLs where memory.object(forKey: url.absoluteString as NSString) == nil {
                let file = diskFile(for: url)
                if let data = try? Data(contentsOf: file),
                   let image = downsampled(data: data) {
                    memory.setObject(image, forKey: url.absoluteString as NSString,
                                     cost: Int(image.size.width * image.size.height * 4))
                }
            }
        }
    }

    private static var diskDir: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("icon-cache", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    // 稳定哈希（FNV-1a），做磁盘缓存文件名
    private static func diskFile(for url: URL) -> URL {
        var hash: UInt64 = 1469598103934665603
        for byte in url.absoluteString.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return diskDir.appendingPathComponent(String(hash, radix: 16) + ".img")
    }

    static func remoteImage(url: URL) async -> UIImage? {
        let key = url.absoluteString
        if let hit = memory.object(forKey: key as NSString) { return hit }
        // 去重：同一 URL 已有任务在跑就等它，不重复下载/解码
        inFlightLock.lock()
        if let existing = inFlight[key] {
            inFlightLock.unlock()
            return await existing.value
        }
        let task = Task<UIImage?, Never>.detached(priority: .userInitiated) {
            let file = diskFile(for: url)
            // 磁盘读+解码在后台，不卡主线程滑动
            if let data = try? Data(contentsOf: file),
               let image = downsampled(data: data) {
                memory.setObject(image, forKey: key as NSString,
                                 cost: Int(image.size.width * image.size.height * 4))
                return image
            }
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = downsampled(data: data) else { return nil }
            try? data.write(to: file)
            memory.setObject(image, forKey: key as NSString,
                             cost: Int(image.size.width * image.size.height * 4))
            return image
        }
        inFlight[key] = task
        inFlightLock.unlock()
        let image = await task.value
        inFlightLock.lock()
        inFlight[key] = nil
        inFlightLock.unlock()
        return image
    }
}

struct GameIconView: View {
    var name: String
    var iconURL: String?
    var size: CGFloat = Tokens.avatarSize
    @State private var image: UIImage?
    // 已加载的图标地址：task 里发现已经是这张图就直接返回，
    // 不重复赋值触发整行重绘（滑动时每个新行都会白重绘一次）
    @State private var loadedKey: String?

    init(name: String, iconURL: String?, size: CGFloat = Tokens.avatarSize) {
        self.name = name
        self.iconURL = iconURL
        self.size = size
        // 内存里已有就直接用，第一帧就是图标，不先闪首字块再换
        let hit = iconURL.flatMap {
            ImageCache.memory.object(forKey: $0 as NSString)
        }
        _image = State(initialValue: hit)
        _loadedKey = State(initialValue: hit == nil ? nil : iconURL)
    }
    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                InitialBadge(name: name, size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: min(Tokens.radius, size * 0.28)))
        .task(id: iconURL) {
            guard loadedKey != iconURL else { return }
            guard let s = iconURL, let url = URL(string: s) else {
                image = nil; loadedKey = nil; return
            }
            if let hit = ImageCache.memory.object(forKey: s as NSString) {
                image = hit; loadedKey = s
                return
            }
            let loaded = await ImageCache.remoteImage(url: url)
            // 等待期间行可能已换成别的游戏，旧结果不写回
            guard !Task.isCancelled else { return }
            image = loaded; loadedKey = loaded == nil ? nil : s
        }
    }
}

// 头像只拿文件名+平台，不订阅 store：Equatable 让父视图重绘时
// 头像参数没变就整块跳过，不连带重绘每个头像；外观不变
struct AvatarView: View, Equatable {
    var avatarFileName: String?
    var platform: String?
    var size: CGFloat = Tokens.avatarSize
    var round: Bool = false
    @State private var image: UIImage?
    @State private var loadedKey: String?

    static func == (lhs: AvatarView, rhs: AvatarView) -> Bool {
        lhs.avatarFileName == rhs.avatarFileName
            && lhs.platform == rhs.platform
            && lhs.size == rhs.size && lhs.round == rhs.round
    }

    init(account: WeChatAccount, size: CGFloat = Tokens.avatarSize, round: Bool = false) {
        self.avatarFileName = account.avatarFileName
        self.platform = account.creditPlatform
        self.size = size
        self.round = round
        let hit = account.avatarFileName.flatMap {
            ImageCache.memory.object(forKey: ("avatar-" + $0) as NSString)
        }
        _image = State(initialValue: hit)
        _loadedKey = State(initialValue: hit == nil ? nil : account.avatarFileName)
    }

    var body: some View {
        // 定死方形框再填图裁剪，头像不变形不缺边
        Color.clear
            .frame(width: size, height: size)
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                        .scaleEffect(round ? 1.12 : 1)
                } else {
                    DefaultAvatarView(size: size, platform: platform)
                }
            }
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: (round || platform == "QQ") ? size / 2 : min(Tokens.radius, size * 0.28)))
        // 没命中缓存时后台读盘解码，不在行渲染时同步读
        .task(id: avatarFileName) {
            guard loadedKey != avatarFileName else { return }
            guard let fileName = avatarFileName else {
                image = nil; loadedKey = nil; return
            }
            if let hit = ImageCache.memory.object(forKey: ("avatar-" + fileName) as NSString) {
                image = hit; loadedKey = fileName
                return
            }
            let loaded = await AppStore.avatarImageAsync(fileName: fileName)
            guard !Task.isCancelled else { return }
            image = loaded; loadedKey = loaded == nil ? nil : fileName
        }
    }
}

// MARK: - 第一层：微信号列表

enum BottomTab { case home, recent, add, wallet, my }

// 底部导航：照小火箭原生液态玻璃 TabBar 的拖法——
// 手指按住拖，选中胶囊中心贴着手指走、高亮跟随，拖动中不切页
// （拖动中切页会换页面 .id，把正在进行的手势打断，胶囊跳过去就拖不下去）；
// 松手才切到落格那一页，胶囊弹簧落格；轻点也走同一套手势、松手切页。
// 拖动状态只存在这个小组件里，手指移动只重绘导航，不重绘整页列表，
// 不然列表跟着每帧重算，胶囊必然跟不上手指、跳着走。
// 里面不放 Button：Button 会抢手势，拖过去松手还会触发点选把拖动结果覆盖掉。
struct BottomCapsuleBarView: View {
    @Binding var selectedTab: BottomTab
    var onSelect: (BottomTab) -> Void
    @Environment(\.colorScheme) private var colorScheme
    // 拖动中胶囊中心的位置（导航内坐标）；nil = 没在拖，胶囊停在选中格
    @State private var dragCenterX: CGFloat? = nil
    // 拖动中手指当前在哪一格（只有高亮跟它，页面松手才切）；nil = 没在拖
    @State private var dragIndex: Int? = nil
    // 手指移动超过一小段才算拖动；没超过就是轻点。
    // 轻点不进拖动态，选中胶囊就不会放大回弹，整条导航都不动
    @State private var isDragging = false
    // 轻点未选中页签时被点那个图标的按压反馈；点已选中页签恒为 nil，什么都不动
    @State private var pressedIndex: Int? = nil
    // 液态玻璃透镜：拖动速度（pt/秒，平滑过）决定胶囊横向拉伸多少。
    // 拖得越快拉得越长、纵向越高、影子越深；手指停住速度衰减回 0，
    // 胶囊恢复拖动态的微微放大；松手弹簧落格。全是 transform，不改布局
    @State private var dragVelocityX: CGFloat = 0
    @State private var lastDragX: CGFloat? = nil
    @State private var lastDragTime: Date? = nil
    // 手指停住后 onChanged 不再来，靠这个延时任务把速度衰减回 0；
    // 每次移动都取消重排，停住约 90ms 后胶囊自己缩回
    @State private var velocityDecayWork: DispatchWorkItem? = nil

    // 拉伸强度 0~1：速度 900pt/秒 拉满。量化到 1/20 档，
    // 免得影子模糊半径每帧都变、Xs Max 上白白重绘
    private var lensStretch: CGFloat {
        let raw = min(abs(dragVelocityX) / 900, 1)
        return (raw * 20).rounded() / 20
    }

    // 首页/最近/加号/账单/我的五格，加号在中间：点它弹菜单不切页，
    // 选中胶囊落它上面松手会弹回原页签（selectedTab 不变）
    private let tabs: [(BottomTab, String, String)] = [
        (.home, "首页", "house.fill"),
        (.recent, "最近", "clock.fill"),
        (.add, "添加菜单", ""), // 加号由系统 Menu 锚点画，这里不画，免得两个叠影
        (.wallet, "账单", "wallet.pass.fill"),
        (.my, "我的", "person.fill"),
    ]

    var body: some View {
        HStack(spacing: 10) {
            GeometryReader { geo in
                // geo 宽含左右各 6 内边距，胶囊区宽要减掉
                let width = geo.size.width - 12
                let segment = width / 5
                let selectedIndex = index(of: selectedTab)
                let highlight = dragIndex ?? selectedIndex
                let pillCenter = dragCenterX ?? center(of: selectedIndex, segment: segment)
                // 透镜拉伸量：拖动中才有，停住衰减回 0 只剩微微放大
                let stretch = dragCenterX == nil ? 0 : lensStretch
                ZStack(alignment: .leading) {
                    // 选中胶囊（81 版样子，碎屏机自定义兜底栏用）：
                    // 拖动时中心跟手指、横向拉长纵向放大、影子加深，
                    // 停住缩回，松手弹簧落格。iOS 26 主力机走原生 TabBar，
                    // 不靠这里仿透镜
                    Capsule()
                        .fill(colorScheme == .dark
                              ? Color.white.opacity(0.20)
                              : Color.white.opacity(0.92))
                        .overlay {
                            Capsule().stroke(
                                LinearGradient(colors: [Color.white.opacity(0.75),
                                                        Color.secondary.opacity(0.16)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 1)
                        }
                        .frame(width: segment, height: 44)
                        .scaleEffect(x: dragCenterX == nil ? 1 : 1.04 + 0.12 * stretch,
                                     y: dragCenterX == nil ? 1 : 1.12 + 0.07 * stretch)
                        .shadow(color: Color.black.opacity(
                                    dragCenterX == nil ? 0.08 : 0.18 + 0.10 * stretch),
                                radius: dragCenterX == nil ? 4 : 10 + 6 * stretch, y: 2)
                        // 拉伸时朝移动方向多探半个拉伸量，像透镜被手指拽长；
                        // 停住 stretch 回 0，探出量跟着收回
                        .offset(x: pillCenter - segment / 2
                                + (dragVelocityX >= 0 ? 1 : -1) * segment * 0.06 * stretch)
                        .animation(.spring(response: 0.24, dampingFraction: 0.72),
                                   value: dragCenterX == nil)
                        .animation(.spring(response: 0.30, dampingFraction: 0.78),
                                   value: stretch)
                        .allowsHitTesting(false)

                    HStack(spacing: 0) {
                        ForEach(Array(tabs.enumerated()), id: \.offset) { pair in
                            tabLabel(tab: pair.element.0, title: pair.element.1,
                                     icon: pair.element.2,
                                     selected: highlight == pair.offset,
                                     pressed: pressedIndex == pair.offset,
                                     // 拖动时高亮图标文字跟着放大，
                                     // 拖得快放得更大，停住回落
                                     lensScale: (dragCenterX != nil
                                                 && highlight == pair.offset)
                                         ? 1.12 + 0.08 * stretch : 1,
                                     width: segment)
                        }
                    }
                    .animation(.easeOut(duration: 0.15), value: highlight)
                }
                .frame(width: width, height: 44)
                .padding(6)
                // 玻璃自动适配：iOS 26+ 真 Liquid Glass；
                // Xs Max 等旧系统仿玻璃（渐变高光），不用 ultraThinMaterial
                // 毛玻璃悬在滚动列表上每帧模糊背景必卡，仿玻璃不模糊不卡
                // interactive 关：液态玻璃的交互形变会吃掉拖动手势
                .adaptiveGlass(tint: nil,
                               fallback: Tokens.cardBackground(dark: colorScheme == .dark),
                               interactive: false)
                // 手势挂在玻璃层外面并用 highPriority：玻璃层在里面，
                // 不会把拖动先吃掉；整条胶囊都是可拖区域
                .contentShape(Capsule())
                // 单一手势管点选+拖动：minimumDistance 0 先收到按下，
                // 但移动没超过 20pt 只算轻点、不进拖动态——阈值加大，
                // 点已选中页签时手指带一点滑动也不会进拖动，
                // 胶囊不放大回弹、导航后面的按钮不跟着晃。
                // 超过 20pt 才进拖动：胶囊从原位按移动量走、高亮跟随，
                // 全程不切页，松手才切到落格页（拖动中切页换 .id 会打断手势）
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            // location 是含 6pt 内边距的坐标，减掉才是胶囊区坐标
                            let x = clamp(value.location.x - 6,
                                          segment / 2, width - segment / 2)
                            if !isDragging {
                                let moved = hypot(value.translation.width,
                                                  value.translation.height)
                                if moved < 8 {
                                    // 轻点阶段：只有点未选中页签时，
                                    // 被点那个图标轻轻压一下；点已选中什么都不动
                                    let idx = nearestIndex(x: x, segment: segment)
                                    pressedIndex = tabs[idx].0 == selectedTab ? nil : idx
                                    return
                                }
                                isDragging = true
                                pressedIndex = nil
                            }
                            // 透镜速度：两次移动的距离/时间，平滑一半防抖；
                            // 每次移动重排衰减任务，手指停住约 90ms 后速度回 0、
                            // 胶囊和图标缩回拖动态的微微放大
                            let now = Date()
                            if let lastX = lastDragX, let lastTime = lastDragTime {
                                let dt = now.timeIntervalSince(lastTime)
                                if dt > 0.001 {
                                    let v = (x - lastX) / CGFloat(dt)
                                    dragVelocityX = dragVelocityX * 0.5
                                        + max(min(v, 1600), -1600) * 0.5
                                }
                            }
                            lastDragX = x
                            lastDragTime = now
                            velocityDecayWork?.cancel()
                            let decay = DispatchWorkItem {
                                withAnimation(.spring(response: 0.32,
                                                      dampingFraction: 0.80)) {
                                    dragVelocityX = 0
                                }
                            }
                            velocityDecayWork = decay
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09,
                                                          execute: decay)
                            // 拖动中只动胶囊和高亮，不切页、不动整条导航。
                            // 胶囊中心 = 进拖动时原位 + 手指之后的移动量，
                            // 不跳到手指位置；高亮按胶囊中心落哪格
                            // 胶囊中心直接贴手指，不按锚点偏移，免得落后一格不跟手
                            let pillX = x
                            dragCenterX = pillX
                            let idx = nearestIndex(x: pillX, segment: segment)
                            if idx != dragIndex {
                                // 跨格轻轻震一下给反馈，第一次进拖动不震
                                if dragIndex != nil { Haptics.tap() }
                                dragIndex = idx
                            }
                        }
                        .onEnded { value in
                            let currentX = clamp(value.location.x - 6,
                                                 segment / 2, width - segment / 2)
                            if !isDragging {
                                // 轻点松手：点已选中页签直接结束，
                                // 不切页、不重载、没动画、没震动
                                let idx = nearestIndex(x: currentX, segment: segment)
                                withAnimation(.spring(response: 0.28,
                                                      dampingFraction: 0.55)) {
                                    pressedIndex = nil
                                }
                                if tabs[idx].0 != selectedTab {
                                    Haptics.tap()
                                    onSelect(tabs[idx].0)
                                }
                                return
                            }
                            isDragging = false
                            // 松手透镜收掉：速度清零，胶囊弹簧落格时不再拉伸
                            velocityDecayWork?.cancel()
                            velocityDecayWork = nil
                            dragVelocityX = 0
                            lastDragX = nil
                            lastDragTime = nil
                            // 松手才切页：落格看松手位置带一点甩动预判，
                            // 甩一下能多走一格，慢慢拖松手就落手指停的那格；
                            // 拖回原格松手不切页，胶囊弹簧回原位
                            let predictedX = clamp(value.predictedEndLocation.x - 6,
                                                   segment / 2, width - segment / 2)
                            // 落格按胶囊中心 + 甩动预判（和拖动同口径）
                            let pillX = dragCenterX ?? currentX
                            let targetX = clamp(pillX + (predictedX - currentX) * 0.45,
                                                segment / 2, width - segment / 2)
                            let idx = nearestIndex(x: targetX, segment: segment)
                            if tabs[idx].0 != selectedTab {
                                Haptics.tap()
                                onSelect(tabs[idx].0)
                            }
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.74)) {
                                dragCenterX = nil
                                dragIndex = nil
                            }
                        }
                )
            }
            .frame(height: 56)

        }
        .padding(.horizontal, Tokens.pageMargin)
        // 顶部留白：列表最后一项和胶囊之间有呼吸感（safeAreaInset 已预留整块高度，不会挡）
        .padding(.top, Tokens.spaceM)
        // 导航胶囊往下贴底一点：底部留白已是 2，
        // 再整体下移 10pt 进一点安全区（离屏幕底仍有距离，不挡 Home 条），
        // 只动位置不动布局，列表让位高度不变、滑动不卡
        .padding(.bottom, 2)
        .offset(y: 10)
        // 键盘弹起导航会收起，拖动状态清掉，免得回来胶囊还停在半路
        .onDisappear {
            dragCenterX = nil
            dragIndex = nil
            isDragging = false
            pressedIndex = nil
            velocityDecayWork?.cancel()
            velocityDecayWork = nil
            dragVelocityX = 0
            lastDragX = nil
            lastDragTime = nil
        }
    }

    private func tabLabel(tab: BottomTab, title: String, icon: String,
                          selected: Bool, pressed: Bool, lensScale: CGFloat,
                          width: CGFloat) -> some View {
        HStack(spacing: Tokens.spaceXS) {
            if tab == .add {
                // 加号只由底部系统 Menu 锚点画一次（同步中也由它换图标），
                // 这里留同尺寸空位，两个叠着会有影
                Color.clear.frame(width: 22, height: 20)
            } else if tab == .wallet {
                WalletBillIcon()
                    .scaleEffect(pressed ? 1.38 : lensScale)
                    .animation(.spring(response: 0.28, dampingFraction: 0.50), value: pressed)
                    .animation(.spring(response: 0.30, dampingFraction: 0.78), value: lensScale)
            } else {
            Image(systemName: icon)
                // 只有图标动：点中放大弹一下，拖动时在透镜下放大；
                // 字不动、不跟着缩放
                .font(.body)
                .scaleEffect(pressed ? 1.38 : lensScale)
                .animation(.spring(response: 0.28, dampingFraction: 0.50), value: pressed)
                .animation(.spring(response: 0.30, dampingFraction: 0.78), value: lensScale)
            }
            if tab != .add {
                Text(title).font(.subheadline).fontWeight(.semibold)
            }
        }
        .foregroundColor(selected
                         ? Tokens.primary(dark: colorScheme == .dark)
                         : .secondary)
        .frame(width: width, height: 44)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
        .accessibilityAction {
            // 已选中的页签不重复触发，不重载页面
            guard tab != selectedTab else { return }
            Haptics.tap()
            onSelect(tab)
        }
    }

    private func index(of tab: BottomTab) -> Int {
        switch tab {
        case .home: return 0
        case .recent: return 1
        case .add: return 2
        case .wallet: return 3
        case .my: return 4
        }
    }

    private func center(of idx: Int, segment: CGFloat) -> CGFloat {
        segment * (CGFloat(idx) + 0.5)
    }

    private func nearestIndex(x: CGFloat, segment: CGFloat) -> Int {
        min(max(Int(x / segment), 0), 4)
    }

    private func clamp(_ x: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
        min(max(x, low), high)
    }
}


// 顶部区收缩偏移：0 = 完全展开，-68 = 完全滑走（只剩搜索框）。
// 偏移按列表滚动距离 1:1 跟随，像顶部区本来就是列表内容的一部分，
// 不会出现滑一段没反应、然后突然跳走的卡住感。
// 不用 @Published 驱动 SwiftUI：滚动时偏移每帧变化，
/// 发布一次就让整个顶部区（按钮+搜索框）重算一遍 body 和布局，
/// Xs Max 上滑动必掉帧。这里直接改顶部区容器的 transform，
/// 只是图层平移，不触发任何 SwiftUI 重绘。
final class HeaderCollapseModel {
    private(set) var offset: CGFloat = 0
    private weak var container: UIView?

    func attach(_ view: UIView) {
        container = view
        apply()
    }

    func update(distance: CGFloat) {
        let next = -min(max(distance, 0), 68)
        if abs(next - offset) > 0.5 {
            offset = next
            apply()
        }
    }

    func reset() {
        if offset != 0 {
            offset = 0
            apply()
        }
    }

    private func apply() {
        guard let container else { return }
        container.transform = CGAffineTransform(translationX: 0, y: offset)
        // 完全滑走就隐藏，不再参与合成；滑一点就禁用触摸，
        // 免得半截按钮/搜索框被点到（和旧行为一致）
        container.isHidden = offset <= -68
        container.isUserInteractionEnabled = offset > -8
        container.accessibilityElementsHidden = offset <= -68
    }
}

// 顶部区装进 UIHostingController，收缩只动容器 transform。
// store 显式传进去（跨 hosting 边界环境对象不自动传递），
// 搜索框焦点在顶部区内部管理，变化回调给外层。
struct HeaderHostingView: UIViewRepresentable {
    var model: HeaderCollapseModel
    var content: HomeHeaderView

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
        context.coordinator.host = host
        model.attach(host.view)
        return host.view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.host?.rootView = content
        model.attach(uiView)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIView,
                      context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 0, height: 68)
    }

    final class Coordinator {
        var host: UIHostingController<HomeHeaderView>?
    }
}

// 只读观察首页 List 底层滚动视图的 contentOffset。
// 不用哨兵行 onAppear/onDisappear：哨兵要滑满顶部区高度才消失，
// 前面像卡住、消失瞬间顶部区又突然跳走；这里按距离比例驱动。
struct HomeScrollObserver: UIViewRepresentable {
    var model: HeaderCollapseModel
    var enabled: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model, enabled: enabled)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        context.coordinator.view = view
        context.coordinator.scheduleAttach()
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.model = model
        context.coordinator.enabled = enabled
        context.coordinator.view = uiView
        context.coordinator.scheduleAttach()
        context.coordinator.evaluate()
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class Coordinator: NSObject {
        var model: HeaderCollapseModel
        var enabled: Bool
        weak var view: UIView?
        private weak var scrollView: UIScrollView?
        private var observation: NSKeyValueObservation?
        private var attachScheduled = false
        private var attempts = 0

        init(model: HeaderCollapseModel, enabled: Bool) {
            self.model = model
            self.enabled = enabled
        }

        func scheduleAttach() {
            guard scrollView == nil, !attachScheduled else { return }
            attachScheduled = true
            DispatchQueue.main.async { [weak self] in
                self?.attachScheduled = false
                self?.attach()
            }
        }

        func detach() {
            observation?.invalidate()
            observation = nil
            scrollView = nil
        }

        func evaluate() {
            guard enabled, let scrollView else { return }
            handle(scrollView)
        }

        private func handle(_ scrollView: UIScrollView) {
            guard enabled else { return }
            // 距离 = 已滑离最顶部的点数；adjustedContentInset 含导航栏和顶部让位，
            // 在最顶部时距离为 0，顶部区完全展开
            model.update(distance: scrollView.contentOffset.y
                         + scrollView.adjustedContentInset.top)
        }

        private func attach() {
            guard scrollView == nil, let view, let window = view.window else {
                retry()
                return
            }
            var candidates: [UICollectionView] = []
            func collect(_ v: UIView) {
                if let cv = v as? UICollectionView { candidates.append(cv) }
                v.subviews.forEach(collect)
            }
            collect(window)

            // 只认看得见的（「我的」页保活叠放但透明度为 0，排除）
            let visible = candidates.filter { cv in
                var current: UIView? = cv
                while let c = current {
                    if c.isHidden || c.alpha < 0.01 { return false }
                    current = c.superview
                }
                return cv.window === window
            }
            // 与观察者同属一个容器（共同祖先最近）的才是首页列表，
            // 详情页/搜索结果的列表共同祖先更远，不会误绑
            let observerAncestors = Set(
                sequence(first: view) { $0.superview }.map { ObjectIdentifier($0) })
            func ancestorDistance(_ cv: UICollectionView) -> Int {
                var current: UIView? = cv
                var steps = 0
                while let c = current {
                    if observerAncestors.contains(ObjectIdentifier(c)) { return steps }
                    steps += 1
                    current = c.superview
                }
                return Int.max
            }
            let target = view.convert(view.bounds, to: window)
            func overlap(_ cv: UICollectionView) -> CGFloat {
                let r = cv.convert(cv.bounds, to: window).intersection(target)
                return r.isNull ? 0 : r.width * r.height
            }
            guard let best = visible.min(by: {
                let d0 = ancestorDistance($0), d1 = ancestorDistance($1)
                if d0 != d1 { return d0 < d1 }
                return overlap($0) > overlap($1)
            }), target.width * target.height < 1
                || overlap(best) > target.width * target.height * 0.5 else {
                retry()
                return
            }
            scrollView = best
            observation = best.observe(\.contentOffset, options: [.initial, .new]) {
                [weak self] sv, _ in self?.handle(sv)
            }
        }

        private func retry() {
            attempts += 1
            // 找不到就停：反复遍历整个窗口找列表本身就会拖卡滑动
            guard attempts < 40, !attachScheduled else { return }
            attachScheduled = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.attachScheduled = false
                self?.attach()
            }
        }
    }
}

// 首页顶部区：装在 HeaderHostingView 里，收缩只动图层 transform，
// 滚动时不重绘顶部区、也不带动账号列表重算。

// 点屏幕空白处收键盘：装在窗口上的点按识别，不拦触摸，
// 点输入框和按钮时不收，点其他地方收
struct TapToDismissKeyboard: UIViewRepresentable {
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        weak var tap: UITapGestureRecognizer?
        override init() {
            super.init()
            // 只在键盘弹起时启用点按识别；没键盘时关掉，
            // 免得在老系统上拦住按钮点按（Xs Max 真机点记录/返回没反应）
            NotificationCenter.default.addObserver(
                self, selector: #selector(keyboardShown),
                name: UIResponder.keyboardWillShowNotification, object: nil)
            NotificationCenter.default.addObserver(
                self, selector: #selector(keyboardHidden),
                name: UIResponder.keyboardWillHideNotification, object: nil)
        }
        @objc func keyboardShown() { tap?.isEnabled = true }
        @objc func keyboardHidden() { tap?.isEnabled = false }
        @objc func tapped() {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil, from: nil, for: nil)
        }
        // 与列表滚动、行点按、左滑删除同时识别，不抢手势
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView
                    || current is UIControl {
                    return false
                }
                view = current.superview
            }
            return true
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        DispatchQueue.main.async {
            guard let window = view.window,
                  window.gestureRecognizers?.contains(where: {
                      $0.name == "tapDismissKeyboard"
                  }) != true else { return }
            let tap = UITapGestureRecognizer(
                target: context.coordinator,
                action: #selector(Coordinator.tapped))
            tap.name = "tapDismissKeyboard"
            tap.isEnabled = false
            context.coordinator.tap = tap
            tap.cancelsTouchesInView = false
            tap.delegate = context.coordinator
            window.addGestureRecognizer(tap)
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

// 键盘收起：点屏幕空白处收，键盘上方加「完成」按钮
struct KeyboardDismissible: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(TapToDismissKeyboard())
            .scrollDismissesKeyboard(.immediately)
    }
}

extension View {
    func keyboardDismissible() -> some View { modifier(KeyboardDismissible()) }
}

struct HomeHeaderView: View {
    // 不订阅 store：body 只用搜索框，订阅会让每次发布都重绘顶部区
    @Binding var search: String
    var onFocusChange: (Bool) -> Void
    @FocusState private var searchFocused: Bool
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
              VStack(spacing: 0) {
                // 首页只留搜索：记录/添加游戏/同步收进底部右边圆加号菜单，
                // 上面不再放三个按钮，观感清爽
                HStack(spacing: Tokens.spaceS) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("搜索游戏", text: $search)
                        .focused($searchFocused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                    if !search.isEmpty {
                        SearchClearButton { search = "" }
                    }
                }
                .padding(.horizontal, Tokens.spaceM)
                .frame(height: 44)
                .background(Tokens.searchBackground(dark: colorScheme == .dark), in: Capsule())
                .animation(.spring(response: 0.32, dampingFraction: 0.55),
                           value: search.isEmpty)
                .padding(.horizontal, Tokens.pageMargin)
                .padding(.top, Tokens.spaceM)
                .padding(.bottom, Tokens.spaceM)
              }
              // 高固定 68 = 上下各 12 + 搜索 44；
              // 偏移跟随列表滚动距离比例变化，不改列表布局，所以不跳、不卡
              .frame(height: 68, alignment: .top)
              // 背景只负责遮住滑到下面的列表行，不拦截触摸：
              // 从搜索区空白处起手上滑也能滚动列表
              .background(Tokens.pageBackground(dark: colorScheme == .dark)
                            .allowsHitTesting(false))
              // 收缩偏移由 HeaderCollapseModel 直接改容器 transform，
              // 这里不观察偏移，滚动时顶部区不重绘
              .onChange(of: searchFocused) { onFocusChange($0) }
    }
}

// 列表整行点击进详情（首页/最近/搜索共用，2026-12-26 用户点头）：
// 整行是 Button，只负责把选中项置上，跳转由列表层单个
// navigationDestination(isPresented:) 推（羊毛 App 同款修法，
// 每行挂一个 destination 会互相冲突）。滑动缩放动画只套行内容，
// 不套点击层——之前缩放套在 NavigationLink 外面，整列点不进、
// 滑一下才行（真机已验）。箭头自己画一个，Button 不带系统箭头。
struct TapNavigationRow<Label: View>: View {
    var scrollIndex: Int = 0
    private let action: () -> Void
    private let label: () -> Label

    init(scrollIndex: Int = 0,
         action: @escaping () -> Void,
         @ViewBuilder label: @escaping () -> Label) {
        self.scrollIndex = scrollIndex
        self.action = action
        self.label = label
    }

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: Tokens.spaceS) {
                label()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.secondary.opacity(0.6))
            }
            // 缩放只套内容：点击框是整行 Button，不跟缩放走
            .modifier(HomeRowScrollEffect(index: scrollIndex))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// 小铃铛点开的通知列表：谁信用分发生变化、旧分 → 新分、什么时候变的。
// 打开即标已读（红点清零），但本次打开时未读的那几条仍带红点，方便认。
struct CreditNoticeListView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var unreadIDs: Set<UUID> = []

    var body: some View {
        NavigationView {
            Group {
                if store.creditNotices.isEmpty {
                    VStack(spacing: Tokens.spaceM) {
                        Image(systemName: "bell.slash")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("还没有新的消息通知")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(store.creditNotices) { notice in
                        if notice.kind == "returnActivity",
                           let lines = notice.returnLines, !lines.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(notice.title)
                                        .font(.body.weight(.semibold))
                                    Spacer()
                                    Text(notice.date,
                                         format: .dateTime.month().day().hour().minute())
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    if unreadIDs.contains(notice.id) {
                                        Circle().fill(Color.red)
                                            .frame(width: 8, height: 8)
                                    }
                                }
                                ForEach(lines, id: \.accountID) { line in
                                    HStack(spacing: Tokens.spaceM) {
                                        if let account = store.account(line.accountID) {
                                            AvatarView(account: account, size: 44)
                                        } else {
                                            ZStack {
                                                Circle()
                                                    .fill(Color.secondary.opacity(0.15))
                                                    .frame(width: 44, height: 44)
                                                Text(String(line.accountName.prefix(1)))
                                                    .font(.body.weight(.semibold))
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: Tokens.spaceS) {
                                                Text(line.accountName)
                                                    .font(.body.weight(.semibold))
                                                    .lineLimit(1)
                                                if let zone = line.serverZone,
                                                   !zone.isEmpty {
                                                    ZoneChip(text: zone)
                                                }
                                            }
                                            if let nick = line.gameNickname,
                                               !nick.isEmpty {
                                                Text("游戏名：\(nick)")
                                                    .font(.subheadline)
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                                    .truncationMode(.tail)
                                            }
                                            Text(line.statusText)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundColor(
                                                    line.state == "logged" ? .green
                                                    : line.state == "full" ? .orange
                                                    : .red)
                                        }
                                        .layoutPriority(1)
                                        Spacer(minLength: Tokens.spaceS)
                                        // 天数文字灰色，只有已活跃的阿拉伯数字变颜色、大一号粗体
                                        // 每段各自设字号颜色，外层不再统一设，免得盖掉数字的大字
                                        (Text("已活跃")
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                            + Text("\(line.activeDays)")
                                                .font(.body.weight(.bold))
                                                .foregroundColor(line.daysNumberColor)
                                            + Text(line.daysSuffixText)
                                                .font(.subheadline)
                                                .foregroundColor(.secondary))
                                            .multilineTextAlignment(.trailing)
                                            .fixedSize(horizontal: true, vertical: false)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        } else {
                        HStack(spacing: Tokens.spaceM) {
                            if let account = store.account(notice.accountID) {
                                AvatarView(account: account, size: 44)
                            } else {
                                // 账号已删也留名字首字，不只剩一个铃铛认不出是谁
                                ZStack {
                                    Circle()
                                        .fill(Color.secondary.opacity(0.15))
                                        .frame(width: 44, height: 44)
                                    Text(String(notice.accountName.prefix(1)))
                                        .font(.body.weight(.semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(notice.title)
                                    .font(.body.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(notice.subtitle)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 6) {
                                Text(notice.date,
                                     format: .dateTime.month().day().hour().minute())
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                if unreadIDs.contains(notice.id) {
                                    Circle().fill(Color.red)
                                        .frame(width: 8, height: 8)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("通知")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onAppear {
                store.pruneOldNotices()
                unreadIDs = Set(store.creditNotices.filter { !$0.isRead }.map(\.id))
                store.markAllCreditNoticesRead()
            }
        }
        .navigationViewStyle(.stack)
        // 完成按钮跟主题走，不再单独冒粉色
        .tint(Tokens.primary(dark: colorScheme == .dark))
    }
}

// 顶部导航栏与页面同色、无分隔白边：系统 toolbarBackground 在新系统上
// 仍可能留一条分隔线/边缘高光，这里直接把导航栏外观设成页面底色并清掉阴影。
// 不透明底色，列表滑到下面不透字，也不用毛玻璃模糊，滑动不卡。
struct NavigationBarBackgroundFix: UIViewRepresentable {
    var dark: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        let coordinator = context.coordinator
        DispatchQueue.main.async { apply(from: view, coordinator: coordinator) }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        let coordinator = context.coordinator
        DispatchQueue.main.async { apply(from: uiView, coordinator: coordinator) }
    }

    // 同一个导航栏、深浅没变就不重设外观：以前每次 update 都新建
    // appearance 赋四个属性，滑动重绘时反复做无用功
    final class Coordinator {
        var appliedDark: Bool?
        weak var appliedNavBar: UINavigationBar?
    }

    private func apply(from view: UIView, coordinator: Coordinator) {
        var responder: UIResponder? = view
        while let current = responder, !(current is UIViewController) {
            responder = current.next
        }
        guard let navBar = (responder as? UIViewController)?
            .navigationController?.navigationBar else { return }
        guard coordinator.appliedDark != dark
                || coordinator.appliedNavBar !== navBar else { return }
        coordinator.appliedDark = dark
        coordinator.appliedNavBar = navBar
        let targetColor: UIColor = dark
            ? .black
            : UIColor(red: 0.961, green: 0.961, blue: 0.969, alpha: 1) // #F5F5F7
        // 首页已设过同色外观时新页不再重设：转场中改导航栏外观会
        // 触发整栏重绘，推入动画显得卡（游戏账单页进页卡查到这处）
        if navBar.standardAppearance.backgroundColor == targetColor,
           navBar.scrollEdgeAppearance?.backgroundColor == targetColor {
            return
        }
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = targetColor
        appearance.shadowColor = .clear
        appearance.shadowImage = UIImage()
        navBar.standardAppearance = appearance
        navBar.scrollEdgeAppearance = appearance
        navBar.compactAppearance = appearance
        navBar.compactScrollEdgeAppearance = appearance
    }
}

// 同步中旋转图标单独一个视图：repeatForever 动画只挂在它身上，
// 同步结束整个视图被加号替换、动画随视图销毁（233 真机：
// 以前旋转和加号共用同一 Image，repeatForever 取消不掉，
// 同步完了加号还一直转）
private struct SyncSpinningIcon: View {
    @State private var rotation: Double = 0
    var body: some View {
        Image(systemName: "arrow.triangle.2.circlepath")
            .font(.system(size: 22, weight: .bold))
            .foregroundColor(.white)
            .rotationEffect(.degrees(rotation))
            .onAppear {
                rotation = 0
                withAnimation(.linear(duration: 1)
                    .repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @Namespace private var avatarNamespace
    @Environment(\.colorScheme) var colorScheme
    @State private var search = ""
    @State private var showAdd = false
    @State private var showOneTapRecord = false
    @State private var showOneTapAdd = false
    // 底部悬浮胶囊导航：首页（账号列表）、加号（添加账号）、我的
    @State private var selectedTab: BottomTab = .home
    // 页面滑入方向：往右切页新页从右边滑入，往左切从左边滑入
    @State private var pageSlideFromTrailing = true
    // 选中胶囊的拖动状态在 BottomCapsuleBarView 自己里面，
    // 手指移动只重绘导航小块，不连带整页列表重绘（不然胶囊跟不上手指）
    // 主题卡展开状态放外层，切页重建「我的」也不丢
    @State private var themeExpanded = false
    @State private var toDelete: WeChatAccount?
    @State private var cachedGroups: [GameSearchGroup] = []
    // 首页排序结果缓存：账号变化时才重排，键盘/铃铛/选中等状态
    // 变化触发重绘时不现算排序+分配数组，行顺序不变
    @State private var cachedSortedAccounts: [WeChatAccount] = []
    @State private var syncingAll = false
    @State private var syncMessage: String?
    @State private var showSyncConfirm = false
    // 没账号时点加号菜单里的记录/添加游戏/同步：弹提示先添加账号，不进空页面
    @State private var showNoAccountAlert = false
    // 打开 App 自动同步只跑一次，页面来回出现不重复同步
    @State private var didAutoSync = false
    @State private var searchFocused = false
    @State private var keyboardVisible = false
    // 上滑时顶部按钮区按滚动距离比例滑走，滑回最顶部才完全展开；
    // 偏移直接改顶部区图层 transform，滚动时不触发 SwiftUI 重绘
    @State private var headerCollapse = HeaderCollapseModel()
    @State private var avatarTarget: WeChatAccount?
    @State private var avatarItem: PhotosPickerItem?
    @State private var showAvatarPicker = false
    @State private var avatarMessage: String?
    // 首页右上角小铃铛：点开看信用分变化通知列表
    @State private var showCreditNotices = false
    // 整行点击选中项：点行只置选中，列表层 navigationDestination 推详情
    @State private var selectedAccountID: UUID?
    @State private var selectedGameName: String?
    @State private var tagTargetAccount: WeChatAccount?

    private var query: String {
        search.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // 删除账号弹窗标题按平台叫：QQ 号不能写成微信号
    private var deleteAccountTitle: String {
        "删除这个\(toDelete?.accountKindLabel ?? "账号")？"
    }

    // 一键同步确认框文案：单独抽出来，免得 alert 里长字符串插值让编译器类型推断超时
    private var syncConfirmMessage: String {
        var text = "将同步 \(store.ckAccountIDs.count) 个有接口 的微信号，只更新已添加游戏的最后在玩时间；接口查不到的已添加游戏会标没注册。"
        if !store.creditAccountIDs.isEmpty {
            text += "\(store.creditAccountIDs.count) 个号会顺带查信用分。"
        }
        return text
    }

    // 搜索游戏第一级：先按游戏名分组，只列匹配的游戏，
    // 不把每个号的记录全刷出来（搜「王者」只出王者荣耀、穿越火线-枪战王者各一行）
    private func computeGameGroups() -> [GameSearchGroup] {
        guard !query.isEmpty else { return [] }
        var byName: [String: GameSearchGroup] = [:]
        for account in store.accounts {
            for game in account.games
            where game.name.localizedCaseInsensitiveContains(query)
                || (game.isQQSpeed && (account.visibleCustomTag?
                    .localizedCaseInsensitiveContains(query) ?? false)) {
                var group = byName[game.name] ?? GameSearchGroup(name: game.name,
                                                                 iconURL: game.iconURL,
                                                                 results: [])
                if group.iconURL == nil { group.iconURL = game.iconURL }
                group.results.append((account, game))
                byName[game.name] = group
            }
        }
        let now = Date()
        var groups = Array(byName.values)
        for index in groups.indices { groups[index].finalizeStats(now: now) }
        return groups.sorted {
            if $0.qualifiedCount != $1.qualifiedCount {
                return $0.qualifiedCount > $1.qualifiedCount
            }
            if $0.maxDaysAgo != $1.maxDaysAgo { return $0.maxDaysAgo > $1.maxDaysAgo }
            return $0.name < $1.name
        }
    }

    // 首页按信用分高到低排，没查过分的放最后，同分保持添加顺序。
    // 结果存 cachedSortedAccounts，账号变化/首次出现时才重算，
    // body 重绘直接用缓存，不每帧现排
    private func refreshSortedAccounts() {
        cachedSortedAccounts = store.accounts.enumerated().sorted {
            let a = $0.element.creditScore ?? -1
            let b = $1.element.creditScore ?? -1
            if a != b { return a > b }
            return $0.offset < $1.offset
        }.map { $0.element }
    }

    // 底部导航：iOS 26+ 用系统原生 TabBar（76 版的液态玻璃透镜拖动
    // 是系统给的，自定义栏仿不到一模一样，用户定用回原生）；
    // 碎屏机 iOS 16 用自定义胶囊栏兜底（81 版样子，加号在中间格）。
    @ViewBuilder
    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                nativeBody
            } else {
                legacyBody
            }
        }
        // 搜索/账号/键盘监听只在根上挂一份：以前 pageModifiers 三页
        // 各挂一份，每敲一个搜索字 computeGameGroups 全量算三遍
        .onChange(of: search) { _ in
            cachedGroups = computeGameGroups()
            if !query.isEmpty { headerCollapse.reset() }
        }
        .onChange(of: store.accounts) { _ in
            refreshSortedAccounts()
            if !query.isEmpty { cachedGroups = computeGameGroups() }
            if store.accounts.isEmpty { headerCollapse.reset() }
        }
        .onAppear { refreshSortedAccounts() }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardVisible = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardVisible = false }
    }

    // 原生导航：首页/最近/加号/账单/我的五格，加号在中间（系统 Tab 格子，
    // 不自绘整条导航），透镜拖动、点按回弹全是系统效果。
    // 点加号拦截不切页，弹添加菜单四项：添加账号/记录/添加游戏/同步。
    // 键盘弹起时 pageModifiers 里 toolbar(.hidden, for: .tabBar) 收起整栏。
    @available(iOS 26.0, *)
    private var nativeBody: some View {
        withAutoSync(withCommonSheets(
            TabView(selection: nativeTabSelection) {
                Tab("首页", systemImage: "house.fill", value: BottomTab.home) {
                    // NavigationStack：整行 Button 的 navigationDestination
                    // 要它才推得动页（旧 NavigationView 不认）
                    NavigationStack {
                        pageModifiers(homeContent, title: "游戏记录", showBell: true)
                    }
                }

                Tab("最近", systemImage: "clock.fill", value: BottomTab.recent) {
                    NavigationStack {
                        pageModifiers(recentContent, title: "最近在玩", showBell: false)
                    }
                }

                // 中间加号只占一格位置（不自绘整条导航盖系统，137 教训）：
                // 格子里什么都不画，加号只由底部系统 Menu 锚点画一次，
                // 以前格子里还留一张透明占位图，透镜拖到中间时系统给
                // 占位画灰胶囊、跟错位的黑圆叠成两层重影（227 真机视频）。
                // 整格 disabled：系统不让选它，透镜拖到中间不会切到
                // 这格的空白页、松手弹回原页签；点按由盖在上面的
                // 系统 Menu 锚点接住弹菜单，不受 disabled 影响
                Tab(value: BottomTab.add) {
                    Color.clear
                } label: {
                    Label {
                        Text(syncingAll ? "同步中" : " ")
                    } icon: {
                        EmptyView()
                    }
                }
                .disabled(true)

                // 账单页签用自绘黑灰钱包图标，图标下面显示「账单」（灰卡+黑身+白扣，用户定版），
                // 点进游戏账单页；左上角不再放钱包入口
                Tab(value: BottomTab.wallet) {
                    NavigationStack {
                        GameBillView()
                    }
                } label: {
                    Label {
                        Text("账单")
                    } icon: {
                        // 系统 TabBar 不认自绘视图（217真机只剩文字），
                        // 先把黑灰钱包渲染成图片再给系统显示
                        Image(uiImage: WalletBillIcon.uiImage)
                            .renderingMode(.original)
                    }
                }

                Tab("我的", systemImage: "person.fill", value: BottomTab.my) {
                    NavigationView {
                        pageModifiers(myContent, title: "我的", showBell: false)
                    }
                    .navigationViewStyle(.stack)
                }
            }
            .tint(Tokens.primary(dark: colorScheme == .dark))
        ))
    }

    // 原生 TabBar 选中：点已选中页签系统自己处理（不重载）；
    // 切回首页清顶部收缩
    private var nativeTabSelection: Binding<BottomTab> {
        Binding(
            get: { selectedTab },
            set: { tab in
                if tab == .add {
                    // 加号不切页：点按被底部中间的系统 Menu 锚点接住弹菜单，
                    // 万一落到这里也只拦截不切页，选中态留原页签
                    return
                }
                if tab == .home { headerCollapse.reset() }
                selectedTab = tab
            })
    }

    private var legacyBody: some View {
        withAutoSync(withCommonSheets(
            // NavigationStack 同原生页：navigationDestination 要它推页
            NavigationStack {
                pageModifiers(
                    Group {
                        if selectedTab == .home {
                            homeContent
                        } else if selectedTab == .recent {
                            recentContent
                        } else if selectedTab == .wallet {
                            GameBillView()
                        } else {
                            myContent
                        }
                    }
                    // 页面滑动：新页按切页方向小幅滑入+淡入，旧页不做淡出
                    // （两页交叉淡入会重叠闪烁，真机已验）；只动 transform，
                    // 不改布局、不加模糊，Xs Max 也不卡
                    .id(selectedTab)
                    .transition(.asymmetric(
                        insertion: .offset(x: pageSlideFromTrailing ? 28 : -28)
                            .combined(with: .opacity),
                        removal: .identity)),
                    title: selectedTab == .home ? "游戏记录"
                        : (selectedTab == .recent ? "最近在玩"
                           : (selectedTab == .wallet ? "游戏账单" : "我的")),
                    showBell: selectedTab == .home)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !searchFocused && !keyboardVisible {
                        BottomCapsuleBarView(selectedTab: $selectedTab,
                                             onSelect: { selectTab($0) })
                    }
                }
            }
        ))
    }

    private var homeContent: some View {
    ZStack(alignment: .top) {
      HeaderHostingView(model: headerCollapse,
                        content: HomeHeaderView(
                            search: $search,
                            onFocusChange: { searchFocused = $0 }))
        .frame(maxWidth: .infinity)
        .frame(height: 68)
        .zIndex(1)

        Group {
        if !query.isEmpty {
            // 搜索时搜索区不收缩，内容固定让出 68
            gameSearchResults.padding(.top, 68)
        } else if store.accounts.isEmpty {
            emptyState.padding(.top, 68)
        } else {
            List {
                // 全部账号行共用同一个 now 算统计，不每行新建 Date
                let now = Date()
                ForEach(Array(cachedSortedAccounts.enumerated()),
                        id: \.element.id) { index, account in
                    // 整行 Button 进详情，缩放只套内容（见 TapNavigationRow）
                    TapNavigationRow(scrollIndex: index) {
                        selectedAccountID = account.id
                    } label: {
                        accountRow(account, counts: account.warnCounts(now: now))
                    }
                    // iOS 16（Xs Max）insetGrouped 行内左边距比新系统小，
                    // 头像左边会被卡片裁掉一点；定死左边距两边一致
                    .listRowInsets(EdgeInsets(top: 0, leading: 20,
                                              bottom: 0, trailing: 16))
                    .listRowBackground(Tokens.cardBackground(dark: colorScheme == .dark))
                    .contextMenu {
                        Button {
                            Haptics.tap()
                            avatarTarget = account
                            showAvatarPicker = true
                        } label: {
                            Label("换头像", systemImage: "photo")
                        }
                        Button {
                            Haptics.tap()
                            tagTargetAccount = account
                        } label: {
                            Label(account.visibleCustomTag == nil ? "添加标签" : "编辑标签",
                                  systemImage: "tag")
                        }
                        Button {
                            Haptics.tap()
                            store.setLowCredit(accountID: account.id, !account.isLowCredit)
                        } label: {
                            Label(account.isLowCredit ? "取消信用分不足标记" : "标记信用分不足",
                                  systemImage: account.isLowCredit ? "tag.slash" : "exclamationmark.triangle")
                        }
                        if account.creditPlatform != "QQ" {
                        Button {
                            Haptics.tap()
                            store.setSocialRestricted(accountID: account.id,
                                                      !account.isSocialRestricted)
                        } label: {
                            Label(account.isSocialRestricted ? "取消限制所有社交标记" : "标记限制所有社交",
                                  systemImage: account.isSocialRestricted ? "tag.slash" : "person.2.slash")
                        }
                        }
                        Button {
                            Haptics.tap()
                            store.setAccountBlocked(accountID: account.id,
                                                    !account.isAccountBlocked)
                        } label: {
                            Label(account.isAccountBlocked ? "取消黑号标记" : "标记黑号",
                                  systemImage: account.isAccountBlocked ? "tag.slash" : "nosign")
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // 不能带 role: .destructive：系统会当成立即删除，
                        // 点下去先演行消失动画，删除键被带到中间只露半个
                        Button {
                            // 先让左滑行收回去再弹确认框：
                            // 行还开着就弹 alert，两边动画叠在一起，
                            // 行内容和删除条会重影叠字（真机视频已验）
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                toDelete = account
                            }
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                        .tint(.red)
                    }
                }
                ListBottomSpacer()
            }
            .cardList()
            .navigationDestination(isPresented: Binding(
                get: { selectedAccountID != nil },
                set: { if !$0 { selectedAccountID = nil } })) {
                if let selectedAccountID {
                    AccountDetailView(accountID: selectedAccountID,
                                      avatarNamespace: avatarNamespace)
                }
            }
            // 顶部让出搜索区的 68，列表本身满高；
            // 上滑时内容从搜索区底下穿过去，收缩不改变滚动位置
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 68)
            }
            // 只读列表滚动距离驱动顶部区比例滑走；
            // 搜索/切页/键盘打开时不收缩
            .background(HomeScrollObserver(
                model: headerCollapse,
                enabled: selectedTab == .home && query.isEmpty && !searchFocused))
        }
        }
    }
    }

    private var myContent: some View {
        MyView(embedded: true, themeExpanded: $themeExpanded)
    }

    private var recentContent: some View {
        RecentGamesView()
    }

    private func pageModifiers<V: View>(_ view: V, title: String,
                                        showBell: Bool) -> some View {
        view
  .pageBackground()
  // 搜索/账号/键盘监听在根 body 只挂一份，这里不再重复挂
  // 顶部导航栏只留标题；加号和我的都挪到底部悬浮胶囊导航
  .navigationTitle(title)
  .toolbar {
      // 标题固定居中不动：放 principal，右边小铃铛不把它挤偏
      ToolbarItem(placement: .principal) {
          Text(title)
              .font(AppTheme.current == .system ? .title3.weight(.bold) : .headline)
              .foregroundColor(.primary)
      }
      // 小铃铛只在首页右上角；红点数字是未读的信用分变化通知数。
      // 原生导航三页各一份 pageModifiers，靠 showBell 分，不看 selectedTab
      // （不然切到最近/我的，首页那份也会跟着变）
      if showBell {
          ToolbarItem(placement: .navigationBarTrailing) {
              creditBellButton
          }
      }
  }
  .keyboardDismissible()
  .navigationBarTitleDisplayMode(.inline)
  // 顶部白边去掉：导航栏底色与页面底色完全同色、无分隔线；
  // 不透明，不用毛玻璃对下面滚动的列表每帧做模糊
  .background(NavigationBarBackgroundFix(dark: colorScheme == .dark))
  .ignoresSafeArea(.keyboard, edges: .bottom)
    .toolbar((searchFocused || keyboardVisible) ? .hidden : .visible, for: .tabBar)
    }

    // 首页右上角小铃铛：有未读信用分变化时带红色数字角标（静止显示，不做动画，免得铃铛扭动）
    private var creditBellButton: some View {
        Button {
            Haptics.tap()
            showCreditNotices = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "bell")
                    .font(.body.weight(.semibold))
                    .foregroundColor(.primary)
                    .frame(width: 36, height: 36)
                if store.unreadCreditNoticeCount > 0 {
                    Text(store.unreadCreditNoticeCount > 99
                         ? "99+" : "\(store.unreadCreditNoticeCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Capsule().fill(Color.red))
                        .offset(x: 6, y: -2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressSpringButtonStyle(scale: 0.88))
        .accessibilityLabel(store.unreadCreditNoticeCount > 0
                            ? "通知，\(store.unreadCreditNoticeCount)条未读"
                            : "通知")
    }

    // 底部中间加号的系统菜单：用系统 Menu，不自绘气泡（用户定）。
    // Menu 必须有真实锚点才弹得出来，系统 TabBar 的加号格子挂不了 Menu，
    // 所以锚点盖在底部中间接住点按。加号只由锚点画一次（黑圆白加号、
    // 任何状态不变色，用户定），中间格什么都不画、整格不可选，
    // 不会再有占位跟黑圆叠出重影，也不会拖到中间切空白页。
    // 位置：226 真机浮太高，227 offset 下移 38pt 又过头，黑圆中心比
    // 其他图标低约 30pt、一半掉到导航栏下面（真机截图量过）。
    // 228 上抬 30pt 又太高，黑圆中心比其他图标高约 19pt（真机截图量过）。
    // 229 原生栏再下移 19pt（offset 27）跟其他图标齐平，胶囊栏不动。
    // 点开是系统小菜单，贴着加号上方弹；键盘弹起导航收起时一起藏
    private var addMenuBottomPadding: CGFloat {
        if #available(iOS 26.0, *) { return 24 }
        return 20
    }
    private var addMenuOffsetY: CGFloat {
        if #available(iOS 26.0, *) { return 27 }
        return 4
    }

    @ViewBuilder
    private var addSystemMenu: some View {
        if !keyboardVisible && !searchFocused {
            Menu {
                Button("添加账号") {
                    Haptics.tap()
                    showAdd = true
                }
                Button("记录") {
                    Haptics.tap()
                    if store.accounts.isEmpty { showNoAccountAlert = true }
                    else { showOneTapRecord = true }
                }
                Button("添加游戏") {
                    Haptics.tap()
                    if store.accounts.isEmpty { showNoAccountAlert = true }
                    else { showOneTapAdd = true }
                }
                Button(syncingAll ? "同步中…" : "同步") {
                    requestSyncAll()
                }
                .disabled(syncingAll)
            } label: {
                // 黑色背景 + 白色加号（用户225定，226里面加号细一点第2档）
                ZStack {
                    Circle()
                        .fill(Color.black)
                        .frame(width: 38, height: 38)
                    // 同步中转圈、结束换回静止加号，两个视图分开，
                    // 转圈动画不沾到加号上（233）
                    if syncingAll {
                        SyncSpinningIcon()
                    } else {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                // 点击框和黑圆一样大（235）：以前 72x56 长方形点击框
                // 在导航玻璃底上叠出一块长方形印子，缩到 38x38 圆形
                .frame(width: 38, height: 38)
                .contentShape(Circle())
            }
            // 无边框样式去按钮底板/玻璃影（229）；印子是长方形点击框
            // 叠出来的，235 已缩成和黑圆一样大的圆形点击框
            .menuStyle(.borderlessButton)
            .buttonStyle(.plain)
            .accessibilityLabel("添加菜单")
            .ignoresSafeArea(.container, edges: .bottom)
            .padding(.bottom, addMenuBottomPadding)
            .offset(y: addMenuOffsetY)
        }
    }

    private func withCommonSheets<V: View>(_ view: V) -> some View {
        view
.overlay(alignment: .bottom) { addSystemMenu }
.sheet(isPresented: $showAdd) { AddAccountView() }
.sheet(isPresented: $showCreditNotices) { CreditNoticeListView() }
.photosPicker(isPresented: $showAvatarPicker, selection: $avatarItem, matching: .images)
.onChange(of: avatarItem) { item in
    guard let item, let target = avatarTarget else { return }
    Task {
        let data = try? await item.loadTransferable(type: Data.self)
        await MainActor.run {
            if let data, let image = UIImage(data: data),
               store.updateAvatar(accountID: target.id, image: image) {
                avatarMessage = "头像已更新"
            } else {
                avatarMessage = "头像更新失败"
            }
            avatarItem = nil
            avatarTarget = nil
        }
    }
}
.messageAlert("换头像", message: $avatarMessage)
.sheet(isPresented: $showOneTapRecord) { OneTapRecordView() }
.sheet(item: $tagTargetAccount) { account in
    EditCustomTagView(account: account)
}
.sheet(isPresented: $showOneTapAdd) { OneTapAddGameView() }
// 手动一键同步二次确认：中间弹窗，取消+开始同步
// （alert 挂在 background 空视图上，和下面的结果/删除 alert 不冲突，
//   不用 confirmationDialog，免得新系统弹成气泡）
.background {
    EmptyView()
        .alert("一键同步", isPresented: $showSyncConfirm) {
            Button("取消", role: .cancel) {}
            Button("开始同步") {
                Task { @MainActor in await runSyncAll(showSuccessMessage: true) }
            }
        } message: {
            Text(syncConfirmMessage)
        }
}
.alert("还没有账号", isPresented: $showNoAccountAlert) {
    Button("添加账号") { showAdd = true }
    Button("取消", role: .cancel) {}
} message: {
    Text("先添加账号，再用一键记录、一键添加游戏和一键同步。")
}
.messageAlert("一键同步", message: $syncMessage)
.alert(deleteAccountTitle, isPresented: Binding(
    get: { toDelete != nil },
    set: { if !$0 { toDelete = nil } })) {
    if let account = toDelete {
        Button("取消", role: .cancel) {}
        Button("确认删除", role: .destructive) {
            // 确认框先收完再删行，免得弹窗动画和行消失叠在一起重影。
            // iOS 27 玻璃弹窗淡出比旧系统慢，0.35 秒时弹窗还没消失、
            // 下面行已经上移，弹窗文字和名字叠在一起（真机视频已验），
            // 等 0.8 秒弹窗彻底没了再删行
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                store.deleteAccount(account)
            }
        }
    }
} message: {
    if let account = toDelete {
        Text("「\(account.name)」和它里面的 \(account.games.count) 个游戏记录会一起删掉，删了找不回来。")
    }
}
    }

    private func withAutoSync<V: View>(_ view: V) -> some View {
        view
// 打开 App 自动同步：「我的」里开关打开、且有号存了 CK 时，
// 启动后自动一键同步一次，不用确认；关掉开关不自动
.task {
    guard !didAutoSync else { return }
    didAutoSync = true
    // 信用分每天自动更新一次：过了 0 点第一次打开 App 时补查
    await store.runDailyCreditCheckIfNeeded()
    guard store.autoSyncEnabled,
          !store.ckAccountIDs.isEmpty || !store.creditAccountIDs.isEmpty else { return }
    await runSyncAll(showSuccessMessage: false)
}
        // App 开着跨过凌晨 0 点时准点查一次信用分，查完排下一个 0 点
        .task {
            while !Task.isCancelled {
                let nextMidnight = Calendar.current.nextDate(
                    after: Date(),
                    matching: DateComponents(hour: 0, minute: 0, second: 0),
                    matchingPolicy: .nextTime) ?? Date().addingTimeInterval(3600)
                let wait = max(nextMidnight.timeIntervalSinceNow, 1)
                try? await Task.sleep(
                    nanoseconds: UInt64(wait * 1_000_000_000))
                guard !Task.isCancelled else { return }
                await store.runDailyCreditCheckIfNeeded()
            }
        }
    }

    // 手动一键同步入口共用：没 CK 提示，有 CK 弹二次确认，确认才同步
    private func requestSyncAll() {
        guard !syncingAll else { return }
        if store.accounts.isEmpty {
            showNoAccountAlert = true
            return
        }
        if store.ckAccountIDs.isEmpty && store.creditAccountIDs.isEmpty {
            syncMessage = "还没有号存接口，点开一个微信号，在顶部粘贴 接口"
            return
        }
        Haptics.tap()
        showSyncConfirm = true
    }

    private func selectTab(_ tab: BottomTab) {
        // 中间加号不切页：点按被底部中间的系统 Menu 锚点接住弹菜单，
        // 拖动落格到加号也只弹回原页签，不切页
        if tab == .add {
            return
        }
        guard selectedTab != tab else { return }
        // 页面按方向滑入：新页小幅 offset+淡入，旧页直接消失，
        // 不交叉淡入就不会重叠闪烁；弹簧收得稳（阻尼大）不晃。
        // 选中胶囊的跟手/落格动画在 BottomCapsuleBarView 里面，不受影响。
        // 震动由导航那边在跨格时发，这里不再发，免得一下震两次
        let order: [BottomTab] = [.home, .recent, .wallet, .my]
        if let from = order.firstIndex(of: selectedTab),
           let to = order.firstIndex(of: tab) {
            pageSlideFromTrailing = to > from
        }
        if tab == .home { headerCollapse.reset() }
        withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
            selectedTab = tab
        }
    }

    // 一键同步执行：手动（确认后）和自动（打开 App）共用；
    // 自动同步成功不弹窗打扰，只有失败才提示 CK 可能过期
    @MainActor
    private func runSyncAll(showSuccessMessage: Bool) async {
        guard !syncingAll,
              !store.ckAccountIDs.isEmpty || !store.creditAccountIDs.isEmpty else { return }
        syncingAll = true
        defer { syncingAll = false }
        let r = await store.syncAllCK()
        if showSuccessMessage {
            Haptics.success()
            var msg = "同步了 \(r.okAccounts) 个号，更新了 \(r.updatedGames) 个已添加游戏"
            if r.unregisteredGames > 0 {
                msg += "，\(r.unregisteredGames) 个没注册"
            }
            if !r.failedNames.isEmpty {
                msg += "；\(r.failedNames.joined(separator: "、")) 失败，接口可能过期，重新抓一次"
            }
            if !r.dnfExactErrors.isEmpty {
                msg += "\n抗魔准确数没拿到：" + r.dnfExactErrors.prefix(3).joined(separator: "\n")
                if r.dnfExactErrors.count > 3 {
                    msg += "\n等 \(r.dnfExactErrors.count) 个号"
                }
            }
            syncMessage = msg
        } else if !r.failedNames.isEmpty {
            syncMessage = "自动同步：\(r.failedNames.joined(separator: "、")) 失败，接口可能过期，重新抓一次"
        }
    }

    @ViewBuilder
    var gameSearchResults: some View {
        if cachedGroups.isEmpty {
            VStack(spacing: Tokens.spaceM) {
                Image(systemName: "magnifyingglass").font(.system(size: 40)).foregroundColor(.secondary)
                Text("没有搜到这个游戏").font(.headline).foregroundColor(.secondary)
                Text("所有微信号里都没有「\(query)」的记录")
                    .font(.subheadline).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(Tokens.spaceXL)
        } else {
            List {
                Section {
                    ForEach(Array(cachedGroups.enumerated()),
                            id: \.element.id) { index, group in
                        TapNavigationRow(scrollIndex: index) {
                            selectedGameName = group.name
                        } label: {
                            gameGroupRow(group)
                        }
                        .listRowScrollIn(index: index)
                        .listRowBackground(Tokens.cardBackground(dark: colorScheme == .dark))
                    }
                    ListBottomSpacer()
                } header: {
                    Text("找到 \(cachedGroups.count) 个游戏，点一个看各微信号")
                        .font(.subheadline.bold())
                        .foregroundColor(.secondary)
                        .textCase(nil)
                }
            }
            .cardList()
            .navigationDestination(isPresented: Binding(
                get: { selectedGameName != nil },
                set: { if !$0 { selectedGameName = nil } })) {
                if let selectedGameName {
                    GameSearchDetailView(gameName: selectedGameName)
                }
            }
        }
    }

    // 搜索第一级一行：图标 + 游戏名 + 几个号有 / 几个已满足回归
    func gameGroupRow(_ group: GameSearchGroup) -> some View {
        HStack(spacing: Tokens.spaceM) {
            GameIconView(name: group.name, iconURL: group.iconURL, size: 44)
            VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                Text(group.name).font(.headline).lineLimit(1)
                HStack(spacing: Tokens.spaceS) {
                    Text("\(group.accountCount) 个号有")
                        .font(.subheadline).foregroundColor(.secondary)
                    Text("\(group.qualifiedCount) 个已满足回归")
                        .font(.subheadline.bold())
                        .foregroundColor(group.qualifiedCount > 0 ? Tokens.satisfiedGreen : .secondary)
                }
                // 搜标签时飞车组下面露账号标签胶囊，一眼知道搜到了谁的标签
                let tags = group.results.compactMap { result in
                    result.account.visibleCustomTag.map {
                        (text: $0, color: result.account.customTagColor)
                    }
                }
                if let first = tags.first {
                    HStack(spacing: Tokens.spaceS) {
                        CustomTagChip(text: first.text, colorName: first.color)
                        if tags.count > 1 {
                            Text("等 \(tags.count) 个标签")
                                .font(.caption).foregroundColor(.secondary)
                                .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
            }
            Spacer()
        }
        .frame(minHeight: 56)
    }

    var emptyState: some View {
        VStack(spacing: Tokens.spaceM) {
            Image(systemName: "person.2").font(.system(size: 40)).foregroundColor(.secondary)
            Text("还没有账号")
                .font(.headline).foregroundColor(.secondary)
            Button { showAdd = true } label: {
                Label("添加账号", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .foregroundColor(.primary)
                    .padding(.horizontal, 22).padding(.vertical, 11)
                    // 玻璃按钮：iOS 26+ 真 Liquid Glass，低版本仿玻璃
                    // （adaptiveGlass 内部已分流），不用主题渐变底
                    .adaptiveGlass(tint: nil,
                                   fallback: Tokens.cardBackground(dark: colorScheme == .dark),
                                   kind: .capsule)
            }
            .buttonStyle(PressSpringButtonStyle())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Tokens.spaceXL)
        // 空状态整体往上提：居中太靠下（下面还有导航胶囊占位），
        // 上移后落在屏幕上半部，视觉重心更稳
        .offset(y: -80)
    }

    func accountRow(_ account: WeChatAccount,
                    counts: (orange: Int, red: Int)) -> some View {
        // 平台小胶囊在名字上面，第一行名字+信用分胶囊，第二行游戏数+超15/30天，第三排信用分不足+限制社交
        // 不显示超60天；名字优先完整显示
        HStack(alignment: .center, spacing: Tokens.spaceM) {
            AvatarView(account: account)
                .frame(width: Tokens.avatarSize, height: Tokens.avatarSize)
                .fixedSize()
                .layoutPriority(2)
                // iOS 16 单元格会裁头像左边，内边距让开
                .padding(.leading, 6)
            VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                if let platform = account.creditPlatform {
                    Text(platform)
                        .font(.caption2.bold())
                        .foregroundColor(platform == "QQ"
                            ? Color(red: 0.83, green: 0.69, blue: 0.22) : .white)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(platform == "QQ"
                            ? Color(red: 0.11, green: 0.11, blue: 0.12)
                            : Color(red: 0.03, green: 0.76, blue: 0.38), in: Capsule())
                        .fixedSize()
                }
                HStack(spacing: Tokens.spaceS) {
                    Text(account.name).font(.headline).lineLimit(1)
                        .minimumScaleFactor(0.7).allowsTightening(true)
                        .layoutPriority(1)
                    if let score = account.creditScore { CreditScoreChip(score: score) }
                }
                if let tag = account.visibleCustomTag {
                    CustomTagChip(text: tag, colorName: account.customTagColor)
                }
                HStack(spacing: Tokens.spaceS) {
                    Text("\(account.games.count) 个游戏")
                        .font(.subheadline).foregroundColor(.secondary)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    warnChips(counts: counts)
                }
                if account.isLowCredit || account.isSocialRestricted || account.isAccountBlocked {
                    // 三个胶囊一排排不下，已拉黑换到下一行，不挤名字不裁切
                    if account.isLowCredit && account.isSocialRestricted && account.isAccountBlocked {
                        HStack(spacing: Tokens.spaceS) {
                            LowCreditChip()
                            SocialRestrictedChip()
                        }
                        AccountBlockedChip()
                    } else {
                        HStack(spacing: Tokens.spaceS) {
                            if account.isLowCredit { LowCreditChip() }
                            if account.isSocialRestricted { SocialRestrictedChip() }
                            if account.isAccountBlocked { AccountBlockedChip() }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 76)
        .padding(.vertical, 4)
    }

    func warnChip(text: String, level: Int) -> some View {
        WarnChip(text: text, level: level)
    }

    @ViewBuilder
    func warnChips(counts: (orange: Int, red: Int)) -> some View {
        if counts.orange > 0 { warnChip(text: "超15天 \(counts.orange)", level: 1) }
        if counts.red > 0 { warnChip(text: "超30天 \(counts.red)", level: 2) }
    }
}


// MARK: - 我的
// 底部导航「我的」页面：自动同步开关、备份导出、导入恢复都收在这里。
// embedded 时直接嵌在首页导航里（顶部标题由外层给、没有完成按钮）
struct MyView: View {
    var embedded = false
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    // 主题颜色卡片默认收起，只显示当前颜色；点标题行展开全部色圆
    // 状态由外层持有，切页重建不丢展开状态
    @Binding var themeExpanded: Bool

    var body: some View {
        if embedded {
            content
        } else {
            NavigationView {
                content
                    .navigationTitle("我的")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("完成") { dismiss() }
                                .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                                .fontWeight(.semibold)
                        }
                    }
            }
            .navigationViewStyle(.stack)
        }
    }

    private var content: some View {
            ScrollView {
                VStack(spacing: Tokens.spaceL) {
                    HStack(spacing: Tokens.spaceM) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.current.swatch)
                                .frame(width: 56, height: 56)
                            Image(systemName: "person.fill")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                        }
                        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                            Text("我的数据").font(.title3).fontWeight(.bold)
                            Text("自动同步、备份导出、导入恢复都在这里")
                                .font(.subheadline)
                                .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                        }
                        Spacer()
                    }
                    .padding(Tokens.spaceL)
                    .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))

                    // 主题颜色：选了整个 App 按钮/胶囊/开关一起变，存本机重启还在；
                    // 橙红提醒、绿已满足、红封禁不跟主题变
                    VStack(alignment: .leading, spacing: Tokens.spaceM) {
                        Button {
                            Haptics.tap()
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                themeExpanded.toggle()
                            }
                        } label: {
                            HStack(spacing: Tokens.spaceM) {
                                Image(systemName: "paintpalette.fill")
                                    .font(.title3.weight(.semibold))
                                    .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                                    .frame(width: 40, height: 40)
                                    .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                    Text("主题颜色").font(.headline)
                                    Text(themeExpanded
                                         ? "现在是「\(store.theme.name)」，选了整个 App 一起变"
                                         : "现在是「\(store.theme.name)」，点开换颜色")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                // 收起时只露当前颜色这一个色圆
                                Circle()
                                    .fill(store.theme.swatch)
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle().stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                                    )
                                Image(systemName: "chevron.down")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.secondary)
                                    .rotationEffect(.degrees(themeExpanded ? 180 : 0))
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("主题颜色，现在是\(store.theme.name)，点按\(themeExpanded ? "收起" : "展开")")
                        if themeExpanded {
                        // 主题分类：系统 / 纯色 / 渐变，分开找
                        ForEach([("系统", AppTheme.allCases.filter { $0 == .system }),
                                 ("纯色", AppTheme.allCases.filter { $0 != .system && $0.gradientColors == nil }),
                                 ("渐变", AppTheme.allCases.filter { $0.gradientColors != nil })],
                                id: \.0) { group in
                        VStack(alignment: .leading, spacing: Tokens.spaceS) {
                            Text(group.0)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: Tokens.spaceM)],
                                  spacing: Tokens.spaceM) {
                            ForEach(group.1) { theme in
                                Button {
                                    if store.theme != theme {
                                        Haptics.tap()
                                        store.theme = theme
                                    }
                                } label: {
                                    VStack(spacing: Tokens.spaceS) {
                                        ZStack {
                                            Circle().fill(theme.swatch)
                                                .frame(width: 44, height: 44)
                                            if store.theme == theme {
                                                Image(systemName: "checkmark")
                                                    .font(.headline.weight(.bold))
                                                    .foregroundColor(theme.onPrimary)
                                            }
                                        }
                                        .overlay(
                                            Circle().stroke(
                                                store.theme == theme
                                                    ? theme.primary.opacity(0.55)
                                                    : Color.secondary.opacity(0.25),
                                                lineWidth: store.theme == theme ? 3 : 1)
                                            .frame(width: 52, height: 52)
                                        )
                                        .frame(width: 52, height: 52)
                                        Text(theme.name)
                                            .font(.subheadline.weight(store.theme == theme ? .bold : .medium))
                                            .foregroundColor(store.theme == theme ? .primary : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("主题颜色 \(theme.name)")
                                .accessibilityAddTraits(store.theme == theme ? .isSelected : [])
                            }
                        }
                        }
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(Tokens.spaceL)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark))
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous)
                            .stroke(Tokens.primary(dark: colorScheme == .dark).opacity(0.18), lineWidth: 1)
                    )

                    // 自动同步开关：打开后打开 App 自动同步有 CK 的号，
                    // 不用点一键同步、不用确认；关掉不自动。状态存本机
                    HStack(spacing: Tokens.spaceM) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                            .frame(width: 40, height: 40)
                            .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                            Text("自动同步").font(.headline)
                            // 文案缩短 + 数字和「个有接口的号」之间加不换行连接符，
                            // 换行时整串一起挪到下一行，不会断成「13 / 个有接口的号」
                            Text(store.ckAccountIDs.isEmpty
                                 ? "打开 App 时自动同步有接口的号（暂无）"
                                 : "打开 App 时自动同步 \(store.ckAccountIDs.count)\u{2060}个\u{2060}有\u{2060}接\u{2060}口\u{2060}的\u{2060}号")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        LiquidToggle(isOn: Binding(
                            get: { store.autoSyncEnabled },
                            set: { value in
                                store.autoSyncEnabled = value
                                Haptics.tap()
                            }
                        ), label: "自动同步",
                           hint: "打开 App 时自动同步有接口的微信号")
                    }
                    .padding(Tokens.spaceL)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark))
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous)
                            .stroke(Tokens.primary(dark: colorScheme == .dark).opacity(0.18), lineWidth: 1)
                    )

                    // CK 同步勾选添加新游戏开关：开=单号同步后列全部游戏勾选，
                    // 未添加的可勾选加入；关=只更新已添加，不弹窗
                    HStack(spacing: Tokens.spaceM) {
                        Image(systemName: "checklist")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                            .frame(width: 40, height: 40)
                            .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                            Text("同步时勾选添加新游戏").font(.headline)
                            Text(store.ckPickNewGamesEnabled
                                 ? "开：点单个号同步后列出全部游戏，没添加的可勾选加入"
                                 : "关：同步只更新已添加游戏的时间，不加新游戏")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        LiquidToggle(isOn: Binding(
                            get: { store.ckPickNewGamesEnabled },
                            set: { value in
                                store.ckPickNewGamesEnabled = value
                                Haptics.tap()
                            }
                        ), label: "同步时勾选添加新游戏",
                           hint: "打开后单个号 接口同步会列出全部游戏勾选，关掉只更新已添加")
                    }
                    .padding(Tokens.spaceL)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark))
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous)
                            .stroke(Tokens.primary(dark: colorScheme == .dark).opacity(0.18), lineWidth: 1)
                    )

                    // 最近在玩小头像开关：开=号名胶囊前显示账号小头像，
                    // 关=只显示号名胶囊；默认开，记住选择
                    HStack(spacing: Tokens.spaceM) {
                        Image(systemName: "person.crop.circle")
                            .font(.title3.weight(.semibold))
                            .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                            .frame(width: 40, height: 40)
                            .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                            Text("最近在玩小头像").font(.headline)
                            Text(store.recentShowAccountAvatar
                                 ? "开：最近在玩里号名前面显示小头像"
                                 : "关：最近在玩里只显示号名，不显示小头像")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        LiquidToggle(isOn: Binding(
                            get: { store.recentShowAccountAvatar },
                            set: { value in
                                store.recentShowAccountAvatar = value
                                Haptics.tap()
                            }
                        ), label: "最近在玩小头像",
                           hint: "打开后最近在玩里号名前面显示小头像，关掉只显示号名")
                    }
                    .padding(Tokens.spaceL)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark))
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous)
                            .stroke(Tokens.primary(dark: colorScheme == .dark).opacity(0.18), lineWidth: 1)
                    )

                    BackupView()
                }
                .padding(.horizontal, Tokens.pageMargin)
                .padding(.top, Tokens.spaceL)
                // 底部留白给足：滑到底备份卡（导出/导入按钮）完整露在
                // 导航上方、不被玻璃导航盖住扭曲看着在动
                // （81版真机：点我的时导航后面的导出备份被玻璃扭动）
                .padding(.bottom, 50)
            }
            .pageBackground()
    }
}

// MARK: - 备份导出 / 导入（在「我的」页面里）
// 导出：全部账号+游戏+头像+每号 CK 打包成一个 JSON 文件，分享保存到文件/微信等；
// 含 CK 时导出前先弹窗提醒别发给别人。
// 导入：选备份文件，二次确认后覆盖恢复，CK 一并写回钥匙串；旧备份没 CK 也能导入。
struct BackupView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    @State private var exportFile: ExportFile?
    @State private var showImporter = false
    @State private var pending: PendingBackup?
    @State private var message: String?
    @State private var exportWarning: String?
    @State private var showExportCKConfirm = false

    private struct ExportFile: Identifiable {
        var id = UUID()
        var url: URL
    }
    private struct PendingBackup: Identifiable {
        var id = UUID()
        var payload: BackupPayload
    }

    var body: some View {
            // 备份卡改小一点：导出按钮往上挪，不和底部导航叠在一起被玻璃扭字
            VStack(spacing: 10) {
                VStack(spacing: 6) {
                    Image(systemName: "externaldrive.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                        .frame(width: 40, height: 40)
                        .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark))
                        .clipShape(Circle())
                    Text("现在有 \(store.accounts.count) 个账号、\(store.accounts.reduce(0) { $0 + $1.games.count }) 个游戏记录")
                        .font(.subheadline.weight(.bold))
                    Text("备份包含全部账号、游戏、头像、每号的接口 和信用分链接，导入恢复后不用重新填。含接口 的备份别发给别人。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button {
                    if store.ckAccountIDs.isEmpty && store.creditAccountIDs.isEmpty
                        && store.qqCreditAccountIDs.isEmpty {
                        exportBackup()
                    } else {
                        showExportCKConfirm = true
                    }
                } label: {
                    Label("导出备份", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .primaryGlass()
                        .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle())
                .accessibilityLabel("导出备份文件")

                Button {
                    Haptics.tap()
                    showImporter = true
                } label: {
                    Label("导入备份", systemImage: "square.and.arrow.down")
                        .font(.headline)
                        .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle())
                .accessibilityLabel("从备份文件导入恢复")

                Text("导入会覆盖现在的数据，确认前会再问一次。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding(Tokens.spaceM)
            .background(Tokens.cardBackground(dark: colorScheme == .dark))
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Tokens.radius, style: .continuous)
                    .stroke(Tokens.primary(dark: colorScheme == .dark).opacity(0.18), lineWidth: 1)
            )
            .alert("备份含接口", isPresented: $showExportCKConfirm) {
                Button("取消", role: .cancel) {}
                Button("继续导出") { exportBackup() }
            } message: {
                Text(exportCKMessage)
            }
            .sheet(item: $exportFile, onDismiss: {
                if let warning = exportWarning {
                    exportWarning = nil
                    message = warning
                }
            }) { file in
                ShareSheet(items: [file.url])
            }
            .sheet(isPresented: $showImporter) {
                BackupDocumentPicker { result in
                    showImporter = false
                    handleImport(result)
                }
                .ignoresSafeArea()
            }
            .alert("覆盖恢复？", isPresented: Binding(
                get: { pending != nil },
                set: { if !$0 { pending = nil } })) {
                if let item = pending {
                    Button("取消", role: .cancel) {}
                    Button("确认覆盖", role: .destructive) { restore(item.payload) }
                }
            } message: {
                if let item = pending {
                    Text(restoreMessage(item))
                }
            }
            .messageAlert("备份", message: $message)
    }

    // 备份提示文案预计算，不在 body 里拼长插值（防 type-check 超时）
    private var exportCKMessage: String {
        "这次备份包含 \(store.ckAccountIDs.count) 个号的接口、"
            + "\(store.creditAccountIDs.count) 个号的信用分链接 和 "
            + "\(store.qqCreditAccountIDs.count) 个号的QQ登录，"
            + "谁拿到这个文件谁就能用。只存自己手机/文件里，别发给别人。"
    }
    private func restoreMessage(_ item: PendingBackup) -> String {
        let payload = item.payload
        var parts: [String] = []
        parts.append("备份里有 \(payload.accounts.count) 个账号、"
                     + "\(payload.gameCount) 个游戏记录，会覆盖现在的 "
                     + "\(store.accounts.count) 个账号。")
        if payload.ckCount > 0 {
            parts.append("其中 \(payload.ckCount) 个号的接口会一并恢复。")
        } else {
            parts.append("这份备份没有接口，导入后每个号重新填。")
        }
        if payload.creditCKCount > 0 {
            parts.append("\(payload.creditCKCount) 个号的信用分链接会一并恢复。")
        }
        if payload.qqCreditCKCount > 0 {
            parts.append("\(payload.qqCreditCKCount) 个号的QQ登录会一并恢复。")
        }
        return parts.joined()
    }

    private func exportBackup() {
        do {
            let backup = try store.makeBackup()
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyyMMdd-HHmm"
            let name = "游戏记录备份-\(formatter.string(from: Date())).json"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
            try backup.data.write(to: url, options: .atomic)
            Haptics.tap()
            exportFile = ExportFile(url: url)
            if backup.missingAvatars > 0 {
                exportWarning = "有 \(backup.missingAvatars) 个头像文件找不到，没打包进备份，其他数据都在。"
            }
        } catch {
            message = "导出失败：\(error.localizedDescription)"
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        // 选文件页还没关完就弹确认框，旧系统上弹窗会被吞、看着点了没反应；
        // 先把结果算好，等选文件页关掉再弹。
        var nextPending: PendingBackup?
        var nextMessage: String?
        switch result {
        case .failure(let error):
            nextMessage = "选文件失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                nextPending = PendingBackup(payload: try store.decodeBackup(data))
            } catch {
                nextMessage = error.localizedDescription
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            pending = nextPending
            message = nextMessage
        }
    }

    private func restore(_ payload: BackupPayload) {
        do {
            try store.restoreBackup(payload)
            Haptics.success()
            message = "恢复好了：\(payload.accounts.count) 个账号、\(payload.gameCount) 个游戏记录。\(payload.ckCount > 0 ? "已恢复 \(payload.ckCount) 个号的接口。" : "这份备份没有接口，每个号重新填一次。")\(payload.creditCKCount > 0 ? "已恢复 \(payload.creditCKCount) 个号的信用分链接。" : "")\(payload.qqCreditCKCount > 0 ? "已恢复 \(payload.qqCreditCKCount) 个号的QQ登录。" : "")"
        } catch {
            message = error.localizedDescription
        }
    }
}

// 系统选文件页：SwiftUI 的 fileImporter 在容器里选文件点了没反应，改用系统文档选择器
struct BackupDocumentPicker: UIViewControllerRepresentable {
    var onPick: (Result<[URL], Error>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onPick: (Result<[URL], Error>) -> Void
        init(onPick: @escaping (Result<[URL], Error>) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(.success(urls))
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onPick(.success([]))
        }
    }
}

// 系统分享页：把备份文件存到「文件」、发微信等
struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// 搜索分组：一个游戏名一组，汇总几个号有、几个已满足回归
struct GameSearchGroup: Identifiable {
    var name: String
    var iconURL: String?
    var results: [(account: WeChatAccount, game: GameItem)]
    var id: String { name }
    // 统计只在分组算完时算一次存下来；排序比较和行渲染直接读，
    // 不再每次比较都重建 Set 扫一遍
    var accountCount = 0
    var qualifiedCount = 0
    var maxDaysAgo = 0

    mutating func finalizeStats(now: Date) {
        var accounts = Set<UUID>()
        var qualified = Set<UUID>()
        var maxDays = 0
        for result in results {
            accounts.insert(result.account.id)
            guard !result.game.isNotRegistered && !result.game.isNoRecord else { continue }
            let days = result.game.daysAgo(now: now)
            if days >= result.game.returnThreshold { qualified.insert(result.account.id) }
            if days > maxDays { maxDays = days }
        }
        accountCount = accounts.count
        qualifiedCount = qualified.count
        maxDaysAgo = maxDays
    }
}

// 搜索第二级：点开一个游戏，列这个游戏每个微信号的记录，
// 已满足回归（天天酷跑>=15天、其他>=30天）的排最上面，其次按天数从多到少
struct GameSearchDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    var gameName: String
    @State private var results: [(account: WeChatAccount, game: GameItem)] = []
    @State private var selectedAccountID: UUID?
    @State private var accountCount = 0
    @State private var qualifiedCount = 0

    private func computeResults() {
        var found: [(account: WeChatAccount, game: GameItem)] = []
        for account in store.accounts {
            for game in account.games where game.name == gameName {
                found.append((account, game))
            }
        }
        results = found.sorted {
            // 没注册的排最后，也不算已满足回归
            let aBottom = $0.game.isNotRegistered || $0.game.isNoRecord
            let bBottom = $1.game.isNotRegistered || $1.game.isNoRecord
            if aBottom != bBottom { return !aBottom }
            let aQualified = $0.game.isReturnQualified
            let bQualified = $1.game.isReturnQualified
            if aQualified != bQualified { return aQualified }
            if $0.game.daysAgo != $1.game.daysAgo { return $0.game.daysAgo > $1.game.daysAgo }
            return $0.game.lastLogin < $1.game.lastLogin
        }
        accountCount = Set(results.map { $0.account.id }).count
        qualifiedCount = Set(results.filter {
            $0.game.isReturnQualified
        }.map { $0.account.id }).count
    }

    var body: some View {
        Group {
            if results.isEmpty {
                VStack(spacing: Tokens.spaceM) {
                    Image(systemName: "magnifyingglass").font(.system(size: 40)).foregroundColor(.secondary)
                    Text("没有这个游戏的记录").font(.headline).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(Tokens.spaceXL)
            } else {
                List {
                    Section {
                        ForEach(Array(results.enumerated()),
                                id: \.element.game.id) { index, result in
                            TapNavigationRow(scrollIndex: index) {
                                selectedAccountID = result.account.id
                            } label: {
                                resultRow(account: result.account, game: result.game)
                            }
                            .listRowScrollIn(index: index)
                            .listRowBackground(Tokens.warnBackground(level: result.game.level,
                                                                     dark: colorScheme == .dark))
                        }
                        ListBottomSpacer()
                    } header: {
                        Text("共 \(accountCount) 个号，\(qualifiedCount) 个已满足回归")
                            .font(.subheadline.bold())
                            .foregroundColor(qualifiedCount > 0 ? Tokens.satisfiedGreen : .secondary)
                            .textCase(nil)
                    }
                }
                .cardList()
                .navigationDestination(isPresented: Binding(
                    get: { selectedAccountID != nil },
                    set: { if !$0 { selectedAccountID = nil } })) {
                    if let selectedAccountID {
                        AccountDetailView(accountID: selectedAccountID)
                    }
                }
            }
        }
        .pageBackground()
        .onAppear { computeResults() }
        .onChange(of: store.accounts) { _ in computeResults() }
        .navigationTitle(gameName)
        .navigationBarTitleDisplayMode(.inline)
    }

    func resultRow(account: WeChatAccount, game: GameItem) -> some View {
        HStack(spacing: Tokens.spaceM) {
            AvatarView(account: account, size: 40)
            VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                HStack(spacing: Tokens.spaceS) {
                    Text(account.name).font(.headline).lineLimit(1).layoutPriority(1)
                    if game.isQQSpeed, let zone = game.visibleServerZone {
                        ZoneChip(text: zone).layoutPriority(1)
                    }
                    if game.isBlocked { BlockedChip() }
                    if game.isBanned { BannedChip() }
                    if game.isNotRegistered { NotRegisteredChip() }
                    if account.isLowCredit { LowCreditChip() }
                    if account.isSocialRestricted { SocialRestrictedChip() }
                }
                HStack(spacing: Tokens.spaceS) {
                    returnStatusChip(game: game)
                    if let tag = account.visibleCustomTag {
                        CustomTagChip(text: tag, colorName: account.customTagColor)
                    }
                }
                if game.isQQSpeed, let nick = game.visibleGameNickname {
                    Text(nick)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer()
            Text(game.isNotRegistered ? "没注册" : game.dayText)
                .font(.subheadline.bold())
                .foregroundColor(game.isNotRegistered || game.isNoRecord
                                 ? .secondary
                                 : Tokens.warnColor(level: game.level, dark: colorScheme == .dark))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(minHeight: 52)
    }

    // 回归状态标签：一查就知道哪个号满足回归了（天天酷跑15天、其他30天门槛）
    @ViewBuilder
    func returnStatusChip(game: GameItem) -> some View {
        if game.isNoRecord {
            Text("未记录")
                .font(.caption.bold()).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                .foregroundColor(.secondary)
                .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                .background(Color.secondary.opacity(0.12), in: Capsule())
        } else if game.isNotRegistered {
            Text("没注册")
                .font(.caption.bold()).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                .foregroundColor(.secondary)
                .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                .background(Color.secondary.opacity(0.12), in: Capsule())
        } else if game.daysAgo >= game.returnThreshold {
            Text("已满足回归")
                .font(.caption.bold()).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                .foregroundColor(.white)
                .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                .background(Tokens.satisfiedGreen, in: Capsule())
        } else if game.returnThreshold > 15 && game.daysAgo >= 15 {
            Text("快满足了，还差 \(game.returnThreshold - game.daysAgo) 天到\(game.returnThreshold)天")
                .font(.caption.bold())
                .foregroundColor(Tokens.warnColor(level: 1, dark: colorScheme == .dark))
                .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                .background(Tokens.warnBackground(level: 1, dark: colorScheme == .dark), in: Capsule())
        } else {
            Text("还差 \(game.returnThreshold - game.daysAgo) 天")
                .font(.caption.bold())
                .foregroundColor(.secondary)
                .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                .background(Color.secondary.opacity(0.12), in: Capsule())
        }
    }
}

struct WarnChip: View {
    @Environment(\.colorScheme) var colorScheme
    var text: String
    var level: Int
    var body: some View {
        Text(text)
            .font(.caption.bold())
            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            .foregroundColor(Tokens.warnColor(level: level, dark: colorScheme == .dark))
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(Tokens.warnBackground(level: level, dark: colorScheme == .dark), in: Capsule())
    }
}

// 信用分不足红色小胶囊：提醒这个号可能登不了/领不了
struct LowCreditChip: View {
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 7))
            Text("信用分不足").font(.system(size: 10, weight: .bold)).lineLimit(1)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 5).padding(.vertical, 1.5)
        .background(Color(red: 0.72, green: 0.08, blue: 0.10), in: Capsule())
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("信用分不足")
    }
}

// 信用分六档颜色：0-99红、100-150橙、151-249黄绿、250-300绿、301-349青、350及以上青到蓝渐变
func creditScoreStyle(_ score: Int) -> AnyShapeStyle {
    switch score {
    case ..<100:
        return AnyShapeStyle(Color(red: 245/255, green: 60/255, blue: 30/255))
    case 100...150:
        return AnyShapeStyle(Color(red: 1, green: 170/255, blue: 0))
    case 151...249:
        return AnyShapeStyle(Color(red: 170/255, green: 220/255, blue: 40/255))
    case 250...300:
        return AnyShapeStyle(Color(red: 60/255, green: 210/255, blue: 90/255))
    case 301...349:
        return AnyShapeStyle(Color(red: 30/255, green: 200/255, blue: 170/255))
    default:
        return AnyShapeStyle(LinearGradient(
            colors: [Color(red: 30/255, green: 210/255, blue: 180/255),
                     Color(red: 60/255, green: 120/255, blue: 245/255)],
            startPoint: .leading, endPoint: .trailing))
    }
}

// 信用分胶囊文字颜色：橙/黄绿/绿/青四档底色偏浅，白字看不清（如217黄绿档），
// 用深色字；红档和350及以上渐变底色够深，保留白字。首页胶囊和详情页共用
func creditScoreTextColor(_ score: Int) -> Color {
    switch score {
    case 100...349:
        return Color(red: 20/255, green: 35/255, blue: 20/255)
    default:
        return .white
    }
}

// 信用分小胶囊：首页账号行名字旁显示分数，颜色按六档
struct CreditScoreChip: View {
    var score: Int
    var platform: String? = nil
    var body: some View {
        Text("信用分 \(score)")
            .font(.caption.bold())
            // 数字滚动：分数变了数字上下滚到新值，不生硬跳变
            .contentTransition(.numericText())
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: score)
            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            .foregroundColor(creditScoreTextColor(score))
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(creditScoreStyle(score), in: Capsule())
            .accessibilityLabel("信用分 \(score)")
    }
}

// 限制所有社交红色小胶囊：和信用分不足分开，可同时显示
struct SocialRestrictedChip: View {
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "person.2.slash").font(.system(size: 7))
            Text("限制社交").font(.system(size: 10, weight: .bold)).lineLimit(1)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 5).padding(.vertical, 1.5)
        .background(Color(red: 0.72, green: 0.08, blue: 0.10), in: Capsule())
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("限制所有社交")
    }
}

// 账号黑号黑色小胶囊：信用分够但奖励领不了，手动标手动取消
struct AccountBlockedChip: View {
    var body: some View {
        Text("⊘ 黑号").font(.system(size: 10, weight: .bold))
            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
            .foregroundColor(.white)
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(Color.black, in: Capsule())
            .accessibilityLabel("黑号")
    }
}

// 已拉黑黑色小胶囊：和已封禁分开，可同时显示
struct BlockedChip: View {
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "hand.raised.fill").font(.caption2)
            Text("已拉黑").font(.caption.bold())
        }
        .foregroundColor(.white)
        .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
        .background(Color(red: 0.15, green: 0.15, blue: 0.17), in: Capsule())
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("已拉黑")
    }
}

// 已封禁红色小胶囊：这个号的这个游戏已被封禁
struct BannedChip: View {
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "nosign").font(.caption2)
            Text("已封禁").font(.caption.bold())
        }
        .foregroundColor(.white)
        .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
        .background(Color(red: 0.72, green: 0.08, blue: 0.10), in: Capsule())
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("已封禁")
    }
}

// 未注册浅橙小胶囊：CK 同步后接口查不到这个已添加游戏，记录保留
struct NotRegisteredChip: View {
    var body: some View {
        Text("未注册").font(.caption.bold())
            .foregroundColor(Color(red: 0.77, green: 0.42, blue: 0))
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(Color(red: 1, green: 0.945, blue: 0.87), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel("未注册")
    }
}

// 账号自定义标签彩色胶囊：文字过长截断，不挤名字
struct CustomTagChip: View {
    var text: String
    var colorName: String?
    static func color(_ name: String?) -> Color {
        switch name {
        case "blue": return Color(red: 0.24, green: 0.63, blue: 1.0)
        case "orange": return Color(red: 1.0, green: 0.59, blue: 0.16)
        case "green": return Color(red: 0.18, green: 0.80, blue: 0.44)
        case "purple": return Color(red: 0.62, green: 0.35, blue: 0.95)
        case "red": return Color(red: 0.92, green: 0.26, blue: 0.26)
        default: return Color(red: 1.0, green: 0.36, blue: 0.62) // 粉
        }
    }
    var body: some View {
        Text(text)
            .font(.caption.bold()).lineLimit(1)
            .truncationMode(.tail)
            .foregroundColor(.white)
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(Self.color(colorName), in: Capsule())
            .accessibilityLabel("标签：\(text)")
    }
}

// 区服胶囊：苹果区粉、安卓区绿、自填区服（如微信106区）蓝
struct ZoneChip: View {
    var text: String
    static func color(_ zone: String) -> Color {
        if zone.contains("苹果") { return Color(red: 1.0, green: 0.361, blue: 0.620) }
        if zone.contains("安卓") { return Color(red: 0.24, green: 0.75, blue: 0.42) }
        return Color(red: 0.24, green: 0.63, blue: 1.0)
    }
    var body: some View {
        Text(text)
            .font(.caption.bold()).lineLimit(1)
            .truncationMode(.tail)
            .foregroundColor(.white)
            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
            .background(Self.color(text), in: Capsule())
            .accessibilityLabel("区服：\(text)")
    }
}

// 胶囊自动换行排布（区服胶囊多时折行，不挤出屏幕）
struct ChipFlowLayout: Layout {
    var spacing: CGFloat = 10
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews,
                      cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0; y += rowHeight + spacing; rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth == .infinity ? x : maxWidth,
                      height: y + rowHeight)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX; y += rowHeight + spacing; rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// 手动填 QQ飞车区服/游戏名：区服点选苹果区/安卓区，也可自填（如微信106区）；
// 游戏名文字输入。填一次记着，同步不覆盖，没打回归标签也能填
struct EditSpeedProfileView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var accountID: UUID
    var game: GameItem
    @State private var zone = ""
    @State private var nickname = ""
    // 胶囊名单：固定苹果/安卓 + 这个号这个游戏保存的区 + 当前手打还没保存的区
    private var chipZones: [String] {
        var list = AppStore.fixedZones
            + store.savedZones(accountID: accountID, gameID: game.id)
        let current = zone.trimmingCharacters(in: .whitespacesAndNewlines)
        if !current.isEmpty, !list.contains(current) { list.append(current) }
        return list
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    ChipFlowLayout(spacing: 10) {
                        ForEach(chipZones, id: \.self) { preset in
                            Button {
                                Haptics.tap()
                                zone = preset
                            } label: {
                                ZoneChip(text: preset)
                                    .opacity(zone == preset ? 1 : 0.45)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("区服：\(preset)")
                            .simultaneousGesture(
                                LongPressGesture(minimumDuration: 0.6)
                                    .onEnded { _ in
                                        // 长按删保存的区，只删当前账号当前游戏的；
                                        // 固定苹果/安卓不删
                                        guard store.savedZones(
                                            accountID: accountID,
                                            gameID: game.id).contains(preset)
                                        else { return }
                                        Haptics.tap()
                                        store.deleteSavedZone(
                                            preset, accountID: accountID,
                                            gameID: game.id)
                                    })
                        }
                    }
                    .padding(.vertical, 4)
                    TextField("区服，如：微信106区", text: $zone)
                } header: {
                    Text("区服（这个号这个游戏填过的都保存，点一下选）")
                } footer: {
                    Text("长按胶囊删掉不要的区，苹果区、安卓区固定保留")
                }
                Section {
                    TextField("游戏里的名字", text: $nickname)
                } header: {
                    Text("游戏名")
                }
                if game.visibleServerZone != nil || game.visibleGameNickname != nil {
                    Section {
                        Button(role: .destructive) {
                            store.setSpeedProfile(accountID: accountID,
                                                  gameID: game.id,
                                                  zone: "", nickname: "")
                            dismiss()
                        } label: {
                            Text("清空区服和游戏名")
                        }
                    }
                }
            }
            .navigationTitle("填区服/游戏名")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.setSpeedProfile(accountID: accountID,
                                              gameID: game.id,
                                              zone: zone, nickname: nickname)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                zone = game.serverZone ?? ""
                nickname = game.gameNickname ?? ""
            }
        }
        .navigationViewStyle(.stack)
    }
}

// 回归活动活跃天数：活跃1/2/3天三个圈，登录过的天绿圈打勾，没到的空圈。
// 只在打了回归标签的账号详情 QQ飞车 行下面显示，简洁不乱
struct ReturnActivityView: View {
    var activeCount: Int
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
            HStack(spacing: Tokens.spaceS) {
                Text("QQ飞车回归活动").font(.subheadline.bold())
                Text(activeCount >= 3 ? "已满3天" : "已活跃 \(activeCount) 天")
                    .font(.caption.bold())
                    .foregroundColor(activeCount >= 3
                                     ? Color(red: 0.18, green: 0.80, blue: 0.44)
                                     : CustomTagChip.color("pink"))
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(1...3, id: \.self) { day in
                    VStack(spacing: 3) {
                        Text("活跃\(day)天")
                            .font(.caption).foregroundColor(.secondary)
                            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        ZStack {
                            if activeCount >= day {
                                // 与记录成功同款：绿色圆圈描边+绿色勾，不是实心绿圆白勾
                                Image(systemName: "checkmark.circle")
                                    .resizable().scaledToFit()
                                    .fontWeight(.semibold)
                                    .foregroundColor(.green)
                            } else {
                                Circle().stroke(Color.secondary.opacity(0.45), lineWidth: 1.5)
                            }
                        }
                        .frame(width: 18, height: 18)
                    }
                    if day < 3 {
                        Rectangle()
                            .fill(activeCount > day
                                  ? Color(red: 0.18, green: 0.80, blue: 0.44)
                                  : Color.secondary.opacity(0.25))
                            .frame(height: 2)
                            .padding(.top, 27)
                    }
                }
            }
        }
        .padding(.leading, 56 + Tokens.spaceM)
        .padding(.top, Tokens.spaceXS)
        .padding(.bottom, Tokens.spaceS)
        .accessibilityLabel("QQ飞车回归活动，已活跃 \(activeCount) 天")
    }
}

// 编辑账号标签：写文字、选颜色、可清空；打上「回归」后飞车里显示活跃天数
struct EditCustomTagView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var account: WeChatAccount
    @State private var text = ""
    @State private var colorName = "pink"
    private let colors = ["pink", "blue", "orange", "green", "purple", "red"]
    // 预设标签只留 QQ飞车回归，点完仍可改字改色
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("标签文字，如：QQ飞车回归", text: $text)
                    if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                        CustomTagChip(text: text, colorName: colorName)
                    }
                } header: {
                    Text("账号标签")
                }
                Section {
                    Button {
                        Haptics.tap()
                        text = "QQ飞车回归"
                        colorName = "pink"
                    } label: {
                        CustomTagChip(text: "QQ飞车回归", colorName: "pink")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("预设标签：QQ飞车回归")
                    .padding(.vertical, 4)
                } header: {
                    Text("预设标签，点一下填入")
                }
                Section {
                    HStack(spacing: 14) {
                        ForEach(colors, id: \.self) { name in
                            Button {
                                Haptics.tap()
                                colorName = name
                            } label: {
                                Circle()
                                    .fill(CustomTagChip.color(name))
                                    .frame(width: 34, height: 34)
                                    .overlay {
                                        if colorName == name {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                                .foregroundColor(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("标签颜色")
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("颜色")
                }
                if account.visibleCustomTag != nil {
                    Section {
                        Button(role: .destructive) {
                            store.setCustomTag(accountID: account.id,
                                               text: "", color: colorName)
                            dismiss()
                        } label: {
                            Text("清空标签")
                        }
                    }
                }
            }
            .navigationTitle("编辑标签")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.setCustomTag(accountID: account.id,
                                           text: text, color: colorName)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                text = account.customTag ?? ""
                colorName = account.customTagColor ?? "pink"
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 第二层：某个微信的游戏列表

// 「最近」页：所有账号的游戏按最后在玩时间从近到远排，
// 没注册的不显示；排序结果缓存，只在出现/数据变化时重算，滑动不重算
struct RecentGamesView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme

    private struct Entry: Identifiable {
        let id: String
        let accountID: UUID
        let account: WeChatAccount
        let accountName: String
        let gameName: String
        let iconURL: String?
        let dayText: String
        let game: GameItem
    }

    @State private var entries: [Entry] = []
    @State private var selectedAccountID: UUID?
    // 上次 rebuild 的输入签名：相关数据/当天没变就跳过，
    // 隐藏页签也挂着 onChange，别处变化不全量重建
    @State private var lastRebuildSignature: Int?

    var body: some View {
        Group {
            if entries.isEmpty {
                VStack(spacing: Tokens.spaceM) {
                    Image(systemName: "clock").font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("还没有最近7天的游戏记录").font(.headline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(Tokens.spaceXL)
            } else {
                List {
                    ForEach(Array(entries.enumerated()),
                            id: \.element.id) { index, entry in
                        TapNavigationRow(scrollIndex: index) {
                            selectedAccountID = entry.accountID
                        } label: {
                            HStack(spacing: Tokens.spaceM) {
                                GameIconView(name: entry.gameName,
                                             iconURL: entry.iconURL, size: 48)
                                VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                    HStack(spacing: Tokens.spaceS) {
                                        Text(entry.gameName)
                                            .font(.headline.bold()).lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                        if entry.game.isQQSpeed,
                                           let zone = entry.game.visibleServerZone {
                                            ZoneChip(text: zone).layoutPriority(1)
                                        }
                                    }
                                    HStack(spacing: Tokens.spaceXS) {
                                        if store.recentShowAccountAvatar {
                                            AvatarView(account: entry.account, size: 20)
                                        }
                                        Text(entry.accountName)
                                            .font(.caption.bold()).lineLimit(1)
                                            .foregroundColor(Color(red: 0.83, green: 0.69, blue: 0.22))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color(red: 0.10, green: 0.10, blue: 0.11),
                                                        in: Capsule())
                                        if entry.game.isQQSpeed,
                                           let nick = entry.game.visibleGameNickname {
                                            Text(nick)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                                .lineLimit(1)
                                                .truncationMode(.tail)
                                                .minimumScaleFactor(0.85)
                                                .layoutPriority(1)
                                        }
                                    }
                                }
                                Spacer()
                                Text(entry.dayText).font(.subheadline)
                                    .foregroundColor(.secondary).lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .frame(minHeight: 60)
                        }
                        .listRowScrollIn(index: index)
                        .listRowBackground(
                            Tokens.cardBackground(dark: colorScheme == .dark))
                    }
                    ListBottomSpacer()
                }
                .cardList()
                .navigationDestination(isPresented: Binding(
                    get: { selectedAccountID != nil },
                    set: { if !$0 { selectedAccountID = nil } })) {
                    if let selectedAccountID {
                        AccountDetailView(accountID: selectedAccountID)
                    }
                }
            }
        }
        .onAppear { rebuild() }
        .onChange(of: store.accounts) { _ in rebuild() }
    }

    private func rebuild() {
        let now = Date()
        // 签名只覆盖本页用到的字段（账号名/头像/平台 + 游戏名/
        // 图标/时间/标记/区服/昵称）+ 当天；没变直接跳过，
        // 不读不写 UserDefaults、不拼键、不重排
        var hasher = Hasher()
        hasher.combine(Calendar.current.startOfDay(for: now))
        for account in store.accounts {
            hasher.combine(account.id)
            hasher.combine(account.name)
            hasher.combine(account.avatarFileName)
            hasher.combine(account.creditPlatform)
            for game in account.games {
                hasher.combine(game.id)
                hasher.combine(game.name)
                hasher.combine(game.iconURL)
                hasher.combine(game.lastLogin)
                hasher.combine(game.isNoRecord)
                hasher.combine(game.isNotRegistered)
                hasher.combine(game.serverZone)
                hasher.combine(game.gameNickname)
            }
        }
        let signature = hasher.finalize()
        if signature == lastRebuildSignature { return }
        lastRebuildSignature = signature
        // 最近在玩（用户定）：最近7天进来的保留，到30天自动清理；超7天没进过的不进来
        let start = Calendar.current.startOfDay(for: now)
        let enterCutoff = Calendar.current.date(byAdding: .day, value: -7, to: start) ?? now
        let cleanCutoff = Calendar.current.date(byAdding: .day, value: -30, to: start) ?? now
        let storedKept = Set(UserDefaults.standard.stringArray(forKey: "recentKeptIDs") ?? [])
        var kept = storedKept
        for account in store.accounts {
            for game in account.games {
                let key = "\(account.id.uuidString)-\(game.id.uuidString)"
                if game.isNoRecord || game.isNotRegistered || game.lastLogin < cleanCutoff {
                    kept.remove(key)
                } else if game.lastLogin >= enterCutoff {
                    kept.insert(key)
                }
            }
        }
        // kept 没变不写盘
        if kept != storedKept {
            UserDefaults.standard.set(Array(kept), forKey: "recentKeptIDs")
        }
        var rows: [(lastLogin: Date, entry: Entry)] = []
        for account in store.accounts {
            for game in account.games
            where !game.isNotRegistered && !game.isNoRecord
                && kept.contains("\(account.id.uuidString)-\(game.id.uuidString)") {
                rows.append((game.lastLogin, Entry(
                    id: "\(account.id.uuidString)-\(game.id.uuidString)",
                    accountID: account.id,
                    account: account,
                    accountName: account.name,
                    gameName: game.name,
                    iconURL: game.iconURL,
                    dayText: game.dayText(now: now),
                    game: game)))
            }
        }
        rows.sort {
            if $0.lastLogin != $1.lastLogin { return $0.lastLogin > $1.lastLogin }
            if $0.entry.gameName != $1.entry.gameName {
                return $0.entry.gameName < $1.entry.gameName
            }
            return $0.entry.accountName < $1.entry.accountName
        }
        entries = rows.map { $0.entry }
    }
}

// 记录成功：绿圈先画出来，对勾再一笔勾上
struct SuccessCheckmark: View {
    @State private var circleProgress: CGFloat = 0
    @State private var tickProgress: CGFloat = 0
    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: circleProgress)
                .stroke(Color.green, style: StrokeStyle(lineWidth: 2.5,
                                                        lineCap: .round))
                .rotationEffect(.degrees(-90))
            Path { p in
                p.move(to: CGPoint(x: 6, y: 11))
                p.addLine(to: CGPoint(x: 9.5, y: 14.5))
                p.addLine(to: CGPoint(x: 15, y: 7.5))
            }
            .trim(from: 0, to: tickProgress)
            .stroke(Color.green, style: StrokeStyle(lineWidth: 2.5,
                                                    lineCap: .round,
                                                    lineJoin: .round))
        }
        .frame(width: 21, height: 21)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) { circleProgress = 1 }
            withAnimation(.easeOut(duration: 0.3).delay(0.3)) {
                tickProgress = 1
            }
        }
    }
}

struct AccountDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    var accountID: UUID
    var avatarNamespace: Namespace.ID? = nil
    @State private var search = ""
    @State private var showAdd = false
    @State private var toDelete: GameItem?
    // 可同时点多个记录，每行各自5秒撤销倒计时
    @State private var undoMap: [UUID: (date: Date, notRegistered: Bool?,
                                        noRecord: Bool?, seconds: Int)] = [:]
    // 记录成功动画：绿圈+对勾画出来，约1秒后切到撤销倒计时
    @State private var successIDs: Set<UUID> = []
    @State private var editingGame: GameItem?
    @State private var speedProfileGame: GameItem?
    // 详情行预计算：天数文字/日期文字/等级/今天手动记录过没有，
    // refreshSorted 时一次算好存行模型，滑动重绘不每行新建
    // Date、跑 Calendar 和 DateFormatter，显示文字不变
    struct DetailRow: Identifiable {
        let item: GameItem
        let dayText: String
        let dateText: String
        let level: Int
        let manualRecordedToday: Bool
        var id: UUID { item.id }
    }
    @State private var sorted: [DetailRow] = []
    // 上次 refreshSorted 的输入签名：本账号游戏/搜索词/当天没变
    // 就跳过，别账号变化不连带重排本页
    @State private var lastRefreshGames: [GameItem]?
    @State private var lastRefreshSearch: String?
    @State private var lastRefreshDay: Date?
    @State private var showCKPaste = false
    @State private var showQQCredit = false
    @State private var creditSyncing = false
    @State private var creditMessage: String?
    @State private var syncing = false
    @State private var syncMessage: String?
    @State private var ckSelection: CKSyncSelection?
    // 没添加游戏且勾选添加开关关着时同步：先弹提示，不闷头同步完加 0 个
    @State private var showCKPickOffAlert = false
    @State private var avatarItem: PhotosPickerItem?

    var account: WeChatAccount? { store.account(accountID) }
    private func refreshSorted() {
        // 本账号游戏、搜索词、当天都没变就跳过：store.accounts
        // 任何账号变化都会触发这里，别账号同步不重排本页
        let games = account?.games ?? []
        let today = Calendar.current.startOfDay(for: Date())
        if lastRefreshGames == games, lastRefreshSearch == search,
           lastRefreshDay == today {
            return
        }
        lastRefreshGames = games
        lastRefreshSearch = search
        lastRefreshDay = today
        // 最近玩的排前面：lastLogin 从新到旧，不分组
        let now = Date()
        sorted = games
            .filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
            .sorted {
                let aBottom = $0.isNotRegistered || $0.isNoRecord
                let bBottom = $1.isNotRegistered || $1.isNoRecord
                if aBottom != bBottom { return !aBottom }
                return $0.lastLogin > $1.lastLogin
            }
            .map { item in
                DetailRow(
                    item: item,
                    dayText: item.isNotRegistered ? "没注册"
                        : item.dayText(now: now),
                    dateText: dateText(item.lastLogin),
                    level: item.level(now: now),
                    manualRecordedToday: !item.isNoRecord
                        && !item.isNotRegistered
                        && item.manualRecordedAt.map {
                            Calendar.current.isDateInToday($0)
                        } == true)
            }
    }

    var body: some View {
        Group {
            if let account {
                VStack(spacing: 0) {
                    if sorted.isEmpty {
                        statsBar(account)
                        ckSyncBar(account)
                        emptyState
                    } else {
                        // 不用 insetGrouped：系统给每行左右边距不一致，真机图标/按钮
                        // 上下行整体错位。改 plain + 自己画白卡边框：外边距 12
                        // （边框比原来大一圈），行内左右定死 16，每行图标/名字/
                        // 记录按钮三列成直线；左滑删除、长按菜单照旧。
                        List {
                            // 统计/标记/同步按钮做列表第一行：往上滑跟着列表
                            // 一起收走，滑回最顶部再出来。不加手势和滚动观察，
                            // 免得卡。空状态时仍固定在上面（没列表可滑）。
                            VStack(spacing: 0) {
                                statsBar(account)
                                ckSyncBar(account)
                            }
                            .listRowInsets(EdgeInsets(top: 0, leading: 0,
                                                      bottom: 0, trailing: 0))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            ForEach(Array(sorted.enumerated()), id: \.element.id) { index, row in
                                detailGameRow(index: index, row: row, total: sorted.count)
                                    .listRowScrollIn(index: index)
                                    .modifier(HomeRowScrollEffect(index: index))
                            }
                            ListBottomSpacer()
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .coordinateSpace(name: "detailScroll")
                    }
                }
                .pageBackground()
                .onAppear { refreshSorted() }
                .onChange(of: search) { _ in refreshSorted() }
                .onChange(of: store.accounts) { _ in refreshSorted() }
                .navigationTitle("")
        .keyboardDismissible()
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Tokens.pageBackground(dark: colorScheme == .dark),
                                   for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button { showAdd = true } label: {
                            Text("+ 添加游戏")
                        }
                    }
                }
                .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜索游戏名")
                .sheet(isPresented: $showAdd) { AddGameView(accountID: accountID) }
                .sheet(isPresented: $showCKPaste) {
                    CKPasteView(accountID: accountID, accountName: account.name)
                }
                .fullScreenCover(isPresented: $showQQCredit) {
                    QQCreditLoginView(accountID: accountID, accountName: account.name)
                }
                .sheet(item: $ckSelection) { selection in
                    CKSyncPickerView(selection: selection) { updated, added, unregistered in
                        // 等勾选页关掉再弹结果，避免弹窗和 sheet 打架
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            var text = "同步完成，更新了 \(updated) 个，添加了 \(added) 个游戏"
                            if unregistered > 0 { text += "，\(unregistered) 个没注册" }
                            if let dnfError = selection.dnfExactError {
                                text += "\n抗魔准确数没拿到：\(dnfError)"
                            }
                            syncMessage = text
                        }
                    }
                }
                .messageAlert("信用分", message: $creditMessage)
                .messageAlert("接口同步", message: $syncMessage)
                // 挂 background 空视图，免得和上面两个 alert 冲突只弹一个
                .background {
                    EmptyView()
                        .alert("还不会添加游戏", isPresented: $showCKPickOffAlert) {
                            Button("这次直接勾选添加") { startCKSync(account, pickNew: true) }
                            Button("打开开关并勾选添加") {
                                store.ckPickNewGamesEnabled = true
                                startCKSync(account, pickNew: true)
                            }
                            Button("取消", role: .cancel) {}
                        } message: {
                            Text("这个号还没添加游戏，「同步时勾选添加新游戏」开关没开（在「我的」里），这样同步不会加游戏。可以去「我的」打开开关，或这次直接勾选添加。")
                        }
                }
                .sheet(item: $editingGame) { item in
                    EditGameTimeView(accountID: accountID, game: item)
                }
                .sheet(item: $speedProfileGame) { item in
                    EditSpeedProfileView(accountID: accountID, game: item)
                }
                .alert("删除这个游戏？", isPresented: Binding(
                    get: { toDelete != nil },
                    set: { if !$0 { toDelete = nil } })) {
                    if let item = toDelete {
                        Button("取消", role: .cancel) {}
                        Button("确认删除", role: .destructive) {
                            // 同首页删账号：等弹窗彻底淡出再删行，
                            // 免得弹窗文字和上移的行叠在一起重影
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                store.deleteGame(accountID: accountID, gameID: item.id)
                            }
                        }
                    }
                } message: {
                    if let item = toDelete {
                        Text("「\(item.name)」在这个\(account.accountKindLabel)下的记录会删掉，删了找不回来。")
                    }
                }
            } else {
                Text("这个账号已经删掉了").foregroundColor(.secondary)
            }
        }
    }

    var emptyState: some View {
        VStack(spacing: Tokens.spaceM) {
            Image(systemName: "gamecontroller").font(.system(size: 40)).foregroundColor(.secondary)
            Text(search.isEmpty ? "这个号还没有游戏" : "没找到这个游戏")
                .font(.headline).foregroundColor(.secondary)
            if search.isEmpty {
                Text("点下面按钮，从 App Store 搜游戏添加\n或手动接入游戏中心的URL接口")
                    .font(.subheadline).foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                Button { showAdd = true } label: {
                    Label("添加游戏", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .primaryGlass(kind: .rounded(Tokens.buttonRadius))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Tokens.spaceXL)
    }

    // CK 同步条：有 CK 点同步拉微信我的游戏，没 CK 先粘贴。
    // 「同步时勾选添加新游戏」开：列全部游戏勾选；关：只更新已添加
    func ckSyncBar(_ account: WeChatAccount) -> some View {
        HStack(spacing: Tokens.spaceS) {
            Button {
                guard !syncing else { return }
                if store.hasGameSync(accountID: accountID) {
                    // 一个游戏都没添加、勾选添加开关又关着：同步只会更新 0 个，
                    // 先弹提示让选这次直接勾选或打开开关，别闷头跑完
                    if account.games.isEmpty && !store.ckPickNewGamesEnabled {
                        Haptics.tap()
                        showCKPickOffAlert = true
                    } else {
                        startCKSync(account, pickNew: store.ckPickNewGamesEnabled)
                    }
                } else {
                    showCKPaste = true
                }
            } label: {
                HStack(spacing: Tokens.spaceXS) {
                    if syncing {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    Text(syncing ? "同步中…" :
                         (store.hasGameSync(accountID: accountID) ? "同步游戏时间" : "粘贴接口同步"))
                        .font(.subheadline).fontWeight(.semibold)
                }
                .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark), in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(PressSpringButtonStyle())
            .accessibilityLabel("接口同步游戏时间")
            if true {
                Button { showCKPaste = true } label: {
                    Text(store.hasCK(accountID: accountID) ? "换接口" : "手动填接口")
                        .font(.subheadline).fontWeight(.semibold)
                        .foregroundColor(Tokens.onSecondaryButton(dark: colorScheme == .dark))
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(Tokens.secondaryButtonBackground(dark: colorScheme == .dark), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle())
                .accessibilityLabel("更换接口")
            }
        }
        .padding(.horizontal, Tokens.pageMargin)
        .padding(.bottom, Tokens.spaceS)
    }

    // 单号 CK 同步：pickNew=true 列全部游戏勾选（开关开、或提示里选这次直接勾选）；
    // false 只更新已添加游戏
    func startCKSync(_ account: WeChatAccount, pickNew: Bool) {
        guard !syncing else { return }
        Haptics.tap()
        syncing = true
        Task { @MainActor in
            defer { syncing = false }
            do {
                if pickNew {
                    let result = try await store.fetchCKCandidates(accountID: accountID)
                    if result.candidates.isEmpty {
                        syncMessage = "接口没返回游戏，接口可能过期，重新抓一次"
                    } else {
                        ckSelection = CKSyncSelection(
                            accountID: accountID, accountName: account.name,
                            candidates: result.candidates,
                            unregisteredGameIDs: result.unregisteredGameIDs,
                            dnfExactError: result.dnfExactError)
                    }
                } else {
                    let result = try await store.syncCK(accountID: accountID)
                    Haptics.success()
                    syncMessage = "同步成功，更新了 \(result.updated) 个已添加游戏"
                        + (result.unregistered > 0
                           ? "，\(result.unregistered) 个没注册" : "")
                        + (result.dnfExactError.map { "\n抗魔准确数没拿到：\($0)" } ?? "")
                }
            } catch {
                syncMessage = "同步失败，接口可能过期，重新抓一次"
            }
        }
    }

    func statsBar(_ account: WeChatAccount) -> some View {
        VStack(alignment: .center, spacing: Tokens.spaceS) {
            // 头像居中、名字在头像下面；左边共个数/没注册，
            // 右边超15天在上、超30天在下（用户定，左右不空）
            let counts = account.warnCounts
            let notRegisteredCount = account.games.filter(\.isNotRegistered).count
            HStack(alignment: .center, spacing: Tokens.spaceS) {
                VStack(alignment: .leading, spacing: Tokens.spaceS) {
                    Text("共 \(account.games.count) 个")
                        .font(.caption.bold())
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Tokens.cardBackground(dark: colorScheme == .dark), in: Capsule())
                    if notRegisteredCount > 0 {
                        Text("没注册 \(notRegisteredCount) 个")
                            .font(.caption.bold())
                            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, Tokens.spaceS).padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.14), in: Capsule())
                    }
                }
                .frame(width: 104, alignment: .leading)
                Spacer(minLength: 0)
                AvatarView(account: account, size: 76, round: true)
                .frame(width: 76, height: 76)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: Tokens.spaceS) {
                    if counts.orange > 0 { WarnChip(text: "超15天 \(counts.orange) 个", level: 1) }
                    if counts.red > 0 { WarnChip(text: "超30天 \(counts.red) 个", level: 2) }
                }
                .frame(width: 104, alignment: .trailing)
            }
            .frame(height: 76)
            Text(account.name)
                .font(.title3.bold()).lineLimit(1)
                .minimumScaleFactor(0.7)
            // 信用分胶囊：有已存链接点一下直接同步；没链接扫码，或去接口同步页粘信用分 cURL/手动填分
            // （游戏接口走授权查分真机 -29，微信不认，已停用）
            HStack(spacing: Tokens.spaceS) {
                Button {
                    guard !creditSyncing else { return }
                    if store.hasCreditCK(accountID: account.id) {
                        creditSyncing = true
                        Task { @MainActor in
                            defer { creditSyncing = false }
                            do {
                                let score = try await store.syncCredit(accountID: account.id)
                                creditMessage = "信用分同步好了：\(score)" + (store.lastPunishDiag.map { "\n\($0)" } ?? "")
                            } catch {
                                creditMessage = (store.hasQQCredit(accountID: account.id)
                                    ? "信用分授权时间过期，请重新扫码授权"
                                    : "信用分授权时间过期，请重新扫码授权")

                            }
                        }
                    } else {
                        creditMessage = "还没扫码授权，点「\(account.creditPlatform == "QQ" ? "QQ扫码" : "微信扫码")」授权后就能查"
                    }
                } label: {
                    HStack(spacing: Tokens.spaceXS) {
                        if creditSyncing {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "shield.lefthalf.filled").font(.caption)
                        }
                        Text(creditSyncing ? "查信用分中…" :
                             (account.creditScore.map { "信用分 \($0)" } ?? "未查信用分"))
                            .font(.caption.bold())
                            .contentTransition(.numericText())
                            .animation(.spring(response: 0.45, dampingFraction: 0.85),
                                       value: account.creditScore)
                    }
                    .foregroundColor(account.creditScore.map { creditScoreTextColor($0) } ?? .secondary)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(account.creditScore == nil
                                ? AnyShapeStyle(Tokens.cardBackground(dark: colorScheme == .dark))
                                : creditScoreStyle(account.creditScore!), in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle(scale: 0.94))
                .accessibilityLabel(account.creditScore.map { "信用分 \($0)，点一下重新同步" }
                                    ?? "未查信用分，扫码或在接口同步页粘贴信用分链接")
                if account.creditPlatform != "微信" {
                Button { presentCreditLogin(platform: .qq, accountID: account.id, store: store) { [message = $creditMessage] text in message.wrappedValue = text } } label: {
                    Text("QQ扫码")
                        .font(.caption.bold())
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Tokens.cardBackground(dark: colorScheme == .dark), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle(scale: 0.94))
                .accessibilityLabel("QQ扫码登录查信用分")
                }
                if account.creditPlatform != "QQ" {
                Button { presentCreditLogin(platform: .wx, accountID: account.id, store: store) { [message = $creditMessage] text in message.wrappedValue = text } } label: {
                    Text("微信扫码")
                        .font(.caption.bold())
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Tokens.cardBackground(dark: colorScheme == .dark), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(PressSpringButtonStyle(scale: 0.94))
                .accessibilityLabel("微信扫码登录查信用分")
                }
            if let qb = account.qbBalance {
                Text("Q币 \(String(format: "%.2f", Double(qb) / 100))")
                    .font(.caption.bold()).foregroundColor(.primary)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: qb)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark), in: Capsule())
            } else if account.creditPlatform == "QQ" {
                Text("Q币 --")
                    .font(.caption.bold()).foregroundColor(.secondary)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Tokens.cardBackground(dark: colorScheme == .dark), in: Capsule())
            }
            }
            if let updated = account.creditUpdatedAt {
                Text(creditUpdatedLine(updated: updated, platform: account.creditPlatform))
                    .font(.caption)
                    .foregroundColor(.primary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Tokens.pageMargin).padding(.vertical, Tokens.spaceM)
    }

    @ViewBuilder
    func detailGameRow(index: Int, row: DetailRow, total: Int) -> some View {
        let item = row.item
        VStack(spacing: 0) {
            gameRow(row)
            // 只有打了回归标签的账号，QQ飞车 下面才显示活跃天数
            if item.isQQSpeed, let account, account.hasReturnTag {
                ReturnActivityView(activeCount: account.returnActiveDayCount)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                // 不能带 role: .destructive：系统会当成立即删除，
                // 点下去先演行消失动画，删除键被带到中间只露半个
                Button { toDelete = item } label: {
                    Label("删除", systemImage: "trash")
                }
                .tint(.red)
            }
            .contextMenu {
                Button {
                    Haptics.success()
                    store.record(accountID: accountID, gameID: item.id)
                } label: { Label("记录为现在", systemImage: "checkmark.circle") }
                if item.isQQSpeed {
                    Button {
                        Haptics.tap()
                        speedProfileGame = item
                    } label: {
                        Label("填区服/游戏名", systemImage: "pencil")
                    }
                }
                Button {
                    Haptics.tap()
                    store.setBlocked(accountID: accountID, gameID: item.id, !item.isBlocked)
                } label: {
                    Label(item.isBlocked ? "取消拉黑标记" : "标记已拉黑",
                          systemImage: item.isBlocked ? "hand.raised.slash" : "hand.raised.fill")
                }
                Button {
                    Haptics.tap()
                    store.setBanned(accountID: accountID, gameID: item.id, !item.isBanned)
                } label: {
                    Label(item.isBanned ? "取消封禁标记" : "标记已封禁",
                          systemImage: item.isBanned ? "checkmark.shield" : "nosign")
                }
                Button(role: .destructive) { toDelete = item } label: {
                    Label("删除", systemImage: "trash")
                }
            }
            .padding(.horizontal, Tokens.spaceL)
            .background(
                UnevenRoundedRectangle(
                    topLeadingRadius: index == 0 ? Tokens.radius : 0,
                    bottomLeadingRadius: index == total - 1 ? Tokens.radius : 0,
                    bottomTrailingRadius: index == total - 1 ? Tokens.radius : 0,
                    topTrailingRadius: index == 0 ? Tokens.radius : 0)
                .fill(Tokens.warnBackground(level: item.level, dark: colorScheme == .dark))
            )
            .overlay(alignment: .bottom) {
                if index < total - 1 {
                    Divider().padding(.leading, Tokens.spaceL + 56 + Tokens.spaceM)
                }
            }
            .listRowInsets(EdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 12))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    func gameRow(_ row: DetailRow) -> AnyView { AnyView(gameRowBody(row)) }
    @ViewBuilder func gameRowBody(_ row: DetailRow) -> some View {
        // 天数/等级/文字 refreshSorted 时已预计算，行重绘直接用
        let item = row.item
        let level = row.level
        let dayText = row.dayText
        return HStack(alignment: .center, spacing: Tokens.spaceM) {
            GameIconView(name: item.name, iconURL: item.iconURL, size: 56)
                .frame(width: 56, height: 56)
                .layoutPriority(2)
            VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                HStack(spacing: Tokens.spaceS) {
                    // 游戏名不 fixedSize：长名+抗魔值会把整行撑出屏幕（第一行歪、记录按钮被裁）
                    // 改为缩小字号适配，抗魔值保留完整显示
                    Text(item.name).font(.headline).lineLimit(1)
                        .minimumScaleFactor(0.7).allowsTightening(true)
                    if let desc = item.scoreDesc, !desc.isEmpty {
                        Text(desc.contains("抗魔值") ? desc : desc.replacingOccurrences(of: "抗魔", with: "抗魔值")).font(.footnote.bold())
                            .foregroundColor(.orange).lineLimit(1)
                            .minimumScaleFactor(0.8).allowsTightening(true)
                            .layoutPriority(1)
                    }
                    if item.isQQSpeed, let zone = item.visibleServerZone {
                        ZoneChip(text: zone).layoutPriority(1)
                    }
                    if item.isBlocked { BlockedChip() }
                    if item.isBanned { BannedChip() }
                    if item.isNotRegistered { NotRegisteredChip() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .clipped()
                // 游戏名单独一排完整显示，不和时间挤一行被截断（长了才截断）
                if item.isQQSpeed, let nick = item.visibleGameNickname {
                    Text(nick)
                        .font(.footnote).foregroundColor(.secondary)
                        .lineLimit(1).truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button { editingGame = item } label: {
                    // 天数+日期固定一排：都不截断、不换行，长天数（如488天）靠缩小字号适配
                    HStack(spacing: Tokens.spaceS) {
                        Text(dayText)
                            .font(.body.bold())
                            .foregroundColor(item.isNotRegistered || item.isNoRecord
                                             ? .secondary
                                             : Tokens.warnColor(level: level, dark: colorScheme == .dark))
                            .lineLimit(1)
                        if !item.isNotRegistered && !item.isNoRecord {
                            Text(row.dateText)
                                .font(.footnote.monospacedDigit()).foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Image(systemName: "pencil").font(.caption).foregroundColor(.secondary)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .minimumScaleFactor(0.7)
                    .allowsTightening(true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("修改 \(item.name) 的登录时间")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            // 今天已记录且不在撤销倒计时内：按钮显示已记录，明天自动恢复
            let recordedToday = undoMap[item.id] == nil
                && row.manualRecordedToday
            let showingSuccess = successIDs.contains(item.id)
            Button {
                if recordedToday || showingSuccess { return }
                if let undo = undoMap[item.id] {
                    // 不小心点到：5 秒内再点一次撤销，恢复原日期
                    store.undoRecord(accountID: accountID, gameID: item.id,
                                     date: undo.date,
                                     notRegistered: undo.notRegistered,
                                     noRecord: undo.noRecord)
                    undoMap[item.id] = nil
                    return
                }
                Haptics.success()
                undoMap[item.id] = (item.lastLogin, item.notRegistered,
                                    item.noRecord, 5)
                store.record(accountID: accountID, gameID: item.id)
                // 顺序：震一下 → 撤销倒数5秒 → 绿圈对勾记录成功 → 已记录
                Task {
                    for _ in 0..<5 {
                        try? await Task.sleep(nanoseconds: 1_000_000_000)
                        guard var undo = undoMap[item.id] else { return }
                        undo.seconds -= 1
                        undoMap[item.id] = undo
                    }
                    undoMap[item.id] = nil
                    // 记录成功那一刻同时震一下，和对勾动画一起反馈
                    Haptics.success()
                    withAnimation(.easeOut(duration: 0.35)) {
                        _ = successIDs.insert(item.id)
                    }
                    try? await Task.sleep(nanoseconds: 1_400_000_000)
                    withAnimation(.easeInOut(duration: 0.25)) {
                        _ = successIDs.remove(item.id)
                    }
                }
            } label: {
                HStack(spacing: Tokens.spaceXS) {
                    if showingSuccess {
                        SuccessCheckmark()
                        Text("记录成功")
                    } else {
                        if undoMap[item.id] != nil {
                            Image(systemName: "arrow.uturn.backward")
                        } else if recordedToday {
                            Image(systemName: "checkmark.circle")
                        }
                        Text(undoMap[item.id].map { "撤销 \($0.seconds)" }
                             ?? (recordedToday ? "记录成功" : "记录"))
                    }
                }
                .font(.subheadline.bold())
                .foregroundColor(showingSuccess || recordedToday
                                 ? Color.green
                                 : Tokens.onPrimary(dark: colorScheme == .dark))
                // 各状态同宽，按钮左右边缘每行对齐
                .frame(width: 96, height: 36)
                .background(showingSuccess || recordedToday
                            ? Color.green.opacity(0.14)
                            : Tokens.primary(dark: colorScheme == .dark), in: Capsule())
                .lineLimit(1)
            }
            .buttonStyle(PressSpringButtonStyle(scale: 0.93))
            // 记录成功后不可点，明天自动恢复记录
            .disabled(recordedToday)
            .layoutPriority(2)
            .accessibilityLabel(recordedToday ? "\(item.name) 今天已记录" : "记录 \(item.name) 今天登录")
        }
        .frame(maxWidth: .infinity,
               minHeight: item.visibleGameNickname != nil && item.isQQSpeed ? 88 : 72,
               maxHeight: item.visibleGameNickname != nil && item.isQQSpeed ? 88 : 72,
               alignment: .center)
        .clipped()
    }

    // 格式化器全局复用，不每行新建（新建 DateFormatter 很贵）
    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm"; return f
    }()
    func dateText(_ d: Date) -> String { Self.dateFormatter.string(from: d) }
}

// MARK: - 微信资料截图识别（本机 Vision OCR，识别微信名 + 裁头像）

// 只在本机识别，不上传。OCR 和裁图在后台跑，不卡界面；
// 识别结果只是预填，用户可改名、换图再保存。
enum ProfileScreenshotRecognizer {
    struct BatchItem {
        var name: String
        var avatar: UIImage?
    }
    struct Result {
        var name: String?
        var avatar: UIImage?
        // 群聊天信息网格 / 通讯录列表：一张图识别出的多个微信号；非空时走批量勾选
        var batch: [BatchItem] = []
    }

    static func recognize(data: Data, platform: String = "微信") async -> Result {
        await Task.detached(priority: .userInitiated) {
            recognizeSync(data: data, platform: platform)
        }.value
    }

    private static func candidateScore(_ c: VNRecognizedText) -> Float {
        var score = c.confidence
        let letters = c.string.filter { $0.isLetter && $0.isASCII }
        let hasUpper = letters.contains { $0.isUppercase }
        let hasLower = letters.contains { $0.isLowercase }
        // KOko 这种大小写乱混多半认错；全小写/全大写/首字母大写更可信
        if hasUpper && hasLower {
            let rest = letters.dropFirst()
            if rest.contains(where: { $0.isUppercase }) { score -= 0.6 }
        }
        // m0NESY 这类带数字的名字，候选里有数字的更可信
        if c.string.contains(where: { $0.isNumber }) && hasUpper {
            score += 0.15
        }
        // s1mple 被认成 $1mple：名字里带 $ 多半是 s 认错，扣分
        if c.string.contains("$") { score -= 0.6 }
        return score
    }

    private static func recognizeSync(data: Data, platform: String) -> Result {
        guard let raw = UIImage(data: data),
              let image = normalized(raw),
              let cg = image.cgImage else { return Result() }

        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        textRequest.recognitionLanguages = ["zh-Hans", "en-US"]
        textRequest.usesLanguageCorrection = false
        // 通讯录/群网格名字字高只有图高约 1.5%，低于 Vision 默认最小字高
        // 1/32≈3.1%，不设这个一半名字直接不识别（13 个只出 6 个）
        textRequest.minimumTextHeight = 0.008

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        try? handler.perform([textRequest])
        let observations = textRequest.results ?? []

        // QQ 只认账号管理页：昵称+纯数字QQ号成对才算账号，
        // 界面词（账号与安全/编辑/账号管理等）和单独数字行都不进候选
        if platform == "QQ" {
            let qqBatch = recognizeQQAccounts(
                lines: batchLines(from: observations), cg: cg)
            return Result(name: nil, avatar: nil, batch: qqBatch)
        }

        // 先判批量版式（群网格 / 通讯录列表 / 切换账号页），命中就不跑人脸/矩形检测，省时间
        let batch = recognizeBatch(from: observations, cg: cg)
        if !batch.isEmpty {
            return Result(name: nil, avatar: nil, batch: batch)
        }

        // 单人资料页：原识别保留
        let faceRequest = VNDetectFaceRectanglesRequest()
        let rectRequest = VNDetectRectanglesRequest()
        rectRequest.minimumAspectRatio = 0.75
        rectRequest.maximumAspectRatio = 1.33
        rectRequest.minimumSize = 0.07
        rectRequest.maximumObservations = 12
        try? handler.perform([faceRequest, rectRequest])

        let name = pickName(from: observations)
        let avatar = cropAvatar(from: cg,
                                faces: faceRequest.results ?? [],
                                rectangles: rectRequest.results ?? [])
        return Result(name: name, avatar: avatar)
    }

    // 方向摆正并限制最大边，裁图坐标才对得上，也不占太多内存
    private static func normalized(_ image: UIImage) -> UIImage? {
        // 手机截图（1290×2796）保持原图识别，缩到 2000 会糊掉小字漏识别；
        // 只限制超大照片，防内存爆
        let maxSide: CGFloat = 3200
        let longest = max(image.size.width, image.size.height)
        if image.imageOrientation == .up && longest <= maxSide { return image }
        let scale = min(1, maxSide / longest)
        let newSize = CGSize(width: image.size.width * scale,
                             height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: 批量识别（群聊天信息网格 / 通讯录列表）
    // 网格：头像在名字上方；列表：头像在名字左边。按 OCR 名字框位置推头像框裁图，
    // 不跑人脸检测，27 个号也只是一次 OCR + 小图裁剪，后台跑不卡界面。

    private struct TextLine {
        var text: String
        var box: CGRect // Vision 归一化坐标，原点左下
    }

    private static func batchLines(from observations: [VNRecognizedTextObservation]) -> [TextLine] {
        let bannedExact: Set<String> = [
            "微信", "通讯录", "发现", "我", "发消息", "音视频通话", "朋友圈",
            "展开", "备注", "群公告", "群二维码",
            "查找聊天内容", "添加朋友", "新的朋友", "群聊", "标签", "公众号",
            "企业微信联系人", "仅聊天", "星标朋友", "朋友权限",
            // 微信切换账号页的固定文案，不是账号名
            "关闭", "管理", "当前使用"
        ]
        let bannedContains = [
            "聊天信息", "群二维码", "群公告", "查找聊天",
            "微信号", "地区", "个性签名", "wxid_", "添加到通讯录",
            "轻触头像", "切换账号"
        ]
        // Vision 有时把相邻两行名字并成一个 observation（带换行），
        // 整块当一行会被过滤或只出一个；按行拆开，各取子框再过滤
        var pairs: [(String, CGRect)] = []
        for obs in observations {
            // 取多个候选挑最像名字的：koko 被认成 KOko、m0NESY 被认成
            // MONESY 都是第一候选错、后面候选对；大小写混杂的扣分
            let cands = obs.topCandidates(5).filter { $0.confidence > 0.2 }
            guard let top = cands.max(by: {
                candidateScore($0) < candidateScore($1)
            }) else { continue }
            let full = top.string
            if !full.contains("\n") {
                pairs.append((full, obs.boundingBox))
                continue
            }
            var searchStart = full.startIndex
            for segment in full.split(separator: "\n", omittingEmptySubsequences: true) {
                let seg = String(segment)
                guard let range = full.range(of: seg,
                                             range: searchStart..<full.endIndex)
                else { continue }
                searchStart = range.upperBound
                let box = (try? top.boundingBox(for: range))?.boundingBox
                    ?? obs.boundingBox
                pairs.append((seg, box))
            }
        }
        var lines: [TextLine] = []
        for (rawText, box) in pairs {
            var text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
            while let first = text.first, "·•|<>《》".contains(first) {
                text.removeFirst()
                text = text.trimmingCharacters(in: .whitespaces)
            }
            guard (1...24).contains(text.count) else { continue }
            guard box.midY < 0.955 else { continue } // 状态栏时间/电量
            guard box.minX < 0.93 else { continue } // 通讯录右侧字母索引
            guard !bannedExact.contains(text) else { continue }
            guard !bannedContains.contains(where: { text.contains($0) }) else { continue }
            guard !text.hasPrefix("@") else { continue }
            // 纯符号行（如 @—、分隔线）不是名字；纯数字名字（77）保留
            guard text.unicodeScalars.contains(where: {
                CharacterSet.alphanumerics.contains($0)
            }) else { continue }
            if text.range(of: #"^\d{1,2}:\d{2}$"#, options: .regularExpression) != nil { continue }
            if text.range(of: #"^\d{1,3}%$"#, options: .regularExpression) != nil { continue }
            // 通讯录分组字母 B/C/D 在最左边，单大写字母不当名字
            if text.count == 1, let ch = text.first, ch.isUppercase, ch.isASCII,
               box.minX < 0.09 { continue }
            lines.append(TextLine(text: text, box: box))
        }
        return lines
    }

    private static func median(_ values: [CGFloat]) -> CGFloat? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }

    private static func crop(_ cg: CGImage, rect: CGRect) -> UIImage? {
        // 正方形裁剪：往里收 6%，不带截图里头像的圆角白边
        let side = min(rect.width, rect.height, CGFloat(cg.width), CGFloat(cg.height)) * 0.88
        guard side >= 16 else { return nil }
        let x = min(max(rect.midX - side / 2, 0), CGFloat(cg.width) - side)
        let y = min(max(rect.midY - side / 2, 0), CGFloat(cg.height) - side)
        let r = CGRect(x: x, y: y, width: side, height: side).integral
        guard let cropped = cg.cropping(to: r) else { return nil }
        return UIImage(cgImage: cropped)
    }

    private static func recognizeBatch(from observations: [VNRecognizedTextObservation],
                                       cg: CGImage) -> [BatchItem] {
        let width = CGFloat(cg.width), height = CGFloat(cg.height)
        var lines = batchLines(from: observations)
        guard !lines.isEmpty else { return [] }
        // 微信切换账号页（轻触头像以切换账号）：卡片里名字大字、微信号小字在名字下方，
        // 只取名字 + 左边头像，关闭/管理/标题/当前使用/微信号都不算账号
        // OCR 可能把标题认成「切换帐号」或带空格，去空格后宽松匹配；
        // 标题没认出来时靠卡片结构（名字+下方微信号成对）也能判定，
        // 不能只靠标题，否则会掉进通讯录列表逻辑把微信号也当账号（5 个变 10 个）
        let isSwitchPage = observations.contains { obs in
            guard let top = obs.topCandidates(1).first else { return false }
            let text = top.string.replacingOccurrences(of: " ", with: "")
            return text.contains("轻触")
                || text.contains("切换账")
                || text.contains("切换帐")
                || text.contains("当前使用")
        }
        let switchItems = recognizeSwitchAccount(lines: lines, cg: cg)
        if isSwitchPage, !switchItems.isEmpty { return switchItems }
        // 结构判定：至少 2 对「名字+微信号」且成对行占候选行绝大多数，
        // 通讯录名字行距约 0.06 不会成对，不会误判
        if switchItems.count >= 2 {
            let columnCount = lines.filter {
                $0.box.minX > 0.14 && $0.box.minX < 0.36
            }.count
            if switchItems.count * 2 >= columnCount - 1 { return switchItems }
        }
        guard lines.count >= 2 else { return [] }
        // 批量版式名字字号小（网格/列表），资料页大名字不走批量
        guard let medianHeight = median(lines.map { $0.box.height }),
              medianHeight <= 0.024 else { return [] }

        // 群网格下方是群聊名称等设置行，收起/群聊名称以下不算成员
        if let cutoff = lines.filter({
            $0.text.contains("收起") || $0.text.contains("群聊名称")
        }).map({ $0.box.midY }).max() {
            lines = lines.filter { $0.box.midY > cutoff + 0.01 }
        }
        guard lines.count >= 2 else { return [] }

        // 按行聚类（同一排名字 midY 接近）
        let sortedByY = lines.sorted { $0.box.midY > $1.box.midY }
        var rows: [[TextLine]] = []
        for line in sortedByY {
            if var last = rows.last,
               let first = last.first,
               abs(line.box.midY - first.box.midY) < max(line.box.height, first.box.height) * 0.9 {
                last.append(line)
                rows[rows.count - 1] = last
            } else {
                rows.append([line])
            }
        }
        // 网格一排名字横跨整屏；通讯录一排只有头像里的小字 + 名字，
        // 横向跨度小，不能误判成网格（小字高放开后头像字也会被识别）
        let wideRows = rows.filter { row in
            guard row.count >= 2 else { return false }
            let xs = row.map { $0.box.minX }
            return (xs.max() ?? 0) - (xs.min() ?? 0) > 0.35
        }
        let isGrid = wideRows.contains { $0.count >= 3 }
            || (wideRows.count >= 2 && lines.count >= 4)

        var ordered: [TextLine] = []
        var avatarRect: (TextLine) -> CGRect

        if isGrid {
            ordered = rows.flatMap { $0.sorted { $0.box.minX < $1.box.minX } }
            // 列间距：名字中心 x 聚类后相邻列距离的中位数
            var centers: [CGFloat] = []
            for line in ordered.sorted(by: { $0.box.midX < $1.box.midX }) {
                if let last = centers.last, abs(line.box.midX - last) < 0.04 {
                    continue
                }
                centers.append(line.box.midX)
            }
            var spacings: [CGFloat] = []
            for i in 1..<max(centers.count, 1) where centers.count > 1 {
                spacings.append((centers[i] - centers[i - 1]) * width)
            }
            let spacing = median(spacings) ?? width / 6
            let side = min(max(spacing * 0.78, width * 0.07), width * 0.20)
            avatarRect = { line in
                // 头像在名字上方：底边贴名字顶边上方一点，水平对齐名字中心
                let nameTop = (1 - line.box.maxY) * height
                let gap = line.box.height * height * 0.4
                return CGRect(x: line.box.midX * width - side / 2,
                              y: nameTop - gap - side,
                              width: side, height: side)
            }
        } else {
            // 通讯录列表：名字左对齐成一列（minX 接近），头像在名字左边
            let listLines = lines.filter { $0.box.minX > 0.11 && $0.box.minX < 0.28 }
            guard listLines.count >= 2,
                  let medianMinX = median(listLines.map { $0.box.minX }) else { return [] }
            let aligned = listLines.filter { abs($0.box.minX - medianMinX) < 0.03 }
            guard aligned.count >= 2, aligned.count * 10 >= listLines.count * 7
            else { return [] }
            ordered = aligned.sorted { $0.box.midY > $1.box.midY }
            var spacings: [CGFloat] = []
            for i in 1..<ordered.count {
                spacings.append((ordered[i - 1].box.midY - ordered[i].box.midY) * height)
            }
            // 只取相邻行距（跨分组字母的大间隔不算），中位数更稳
            let rowSpacings = spacings.filter { $0 > 0 && $0 < height * 0.09 }
            let spacing = median(rowSpacings)
                ?? medianHeight * height * 3.5
            // 实测微信通讯录（1290 宽截图）：行距 168、头像 120×120、
            // 头像左 48、名字左 206.5、头像与名字间隔 38.5。
            // 旧算法边长取行距 0.68 且逐行用 OCR 左边，裁框偏右约 8px 又小一圈。
            // 按截图宽度适配机型：主力机 1290 宽实测头像左 48、边长 120；
            // Xs Max 1242 宽等比缩小，不再套主力机像素数
            let side = width * 120 / 1290
            let avatarX = width * 48 / 1290
            // 纵向吸附到等距行格：英文名 OCR 框中心比头像中心低约 5px，
            // 逐行用会上下偏；用行距 + 中位截距推每行中心，整列对齐
            let centers = ordered.map { (1 - $0.box.midY) * height }
            let intercept = median(centers.enumerated().map {
                $0.element - CGFloat($0.offset) * spacing
            }) ?? centers.first ?? 0
            var snappedCenters: [CGFloat] = []
            for (index, center) in centers.enumerated() {
                let snapped = intercept + CGFloat(index) * spacing
                // 吸附后离原中心太远（漏识别一行等）就用原中心，不硬拉
                snappedCenters.append(abs(snapped - center) < spacing * 0.35
                                      ? snapped : center)
            }
            var indexByText: [String: Int] = [:]
            for (index, line) in ordered.enumerated() where indexByText[line.text] == nil {
                indexByText[line.text] = index
            }
            avatarRect = { line in
                let centerY = indexByText[line.text].map { snappedCenters[$0] }
                    ?? (1 - line.box.midY) * height
                return CGRect(x: avatarX, y: centerY - side / 2,
                              width: side, height: side)
            }
        }

        // 同图同名去重（保留第一个），按阅读顺序出结果
        var seen: Set<String> = []
        var items: [BatchItem] = []
        for line in ordered {
            let key = line.text.lowercased().replacingOccurrences(of: " ", with: "")
            guard !key.isEmpty, seen.insert(key).inserted else { continue }
            items.append(BatchItem(name: line.text,
                                   avatar: crop(cg, rect: avatarRect(line))))
        }
        return items.count >= 2 ? items : []
    }

    // QQ 账号管理页：每行左边圆形头像，右边上面昵称、下面纯数字 QQ 号。
    // 只认「昵称行 + 紧跟下方同列纯数字行」成对的行；界面词、单独数字行、
    // 没有昵称配对的数字都不算账号（旧逻辑走微信通讯录列表，认出 26 个，
    // 把账号与安全/编辑/账号管理都当账号，头像还裁成黑块）。
    private static func recognizeQQAccounts(lines: [TextLine],
                                            cg: CGImage) -> [BatchItem] {
        let width = CGFloat(cg.width), height = CGFloat(cg.height)
        let bannedExact: Set<String> = [
            "账号与安全", "编辑", "账号管理", "添加或注册账号", "账号关联",
            "关联QQ号", "关联qq号", "QID", "手机号", "账号", "安全", "设置",
            "消息", "联系人", "动态", "好友", "群聊", "频道", "搜索",
            "当前账号", "切换账号", "退出登录", "添加账号", "注册账号"
        ]
        func isQQNumber(_ text: String) -> Bool {
            let digits = text.replacingOccurrences(of: " ", with: "")
            return (5...12).contains(digits.count)
                && digits.allSatisfy { $0.isNumber && $0.isASCII }
        }
        func isNickname(_ text: String) -> Bool {
            !bannedExact.contains(text)
                && !isQQNumber(text)
                && !text.contains("账号与安全")
                && !text.contains("账号管理")
                && !text.contains("添加或注册")
        }

        let sorted = lines.sorted { $0.box.midY > $1.box.midY }
        // 每对：昵称行、QQ 号、头像中心 y（昵称与 QQ 号两行中间）
        var pairs: [(name: TextLine, number: String, centerY: CGFloat)] = []
        var usedNickname = Set<Int>()

        for (index, line) in sorted.enumerated() {
            // OCR 把昵称和 QQ 号并成一行：「扬洋 3023004776」
            if let match = line.text.range(
                of: #"^(.+?)\s+(\d{5,12})$"#, options: .regularExpression) {
                let whole = String(line.text[match])
                let parts = whole.split(separator: " ")
                if parts.count >= 2 {
                    let nickname = parts.dropLast().joined(separator: " ")
                    let number = String(parts.last!)
                    if isNickname(nickname), line.box.minX < 0.55 {
                        pairs.append((TextLine(text: nickname, box: line.box),
                                      number,
                                      (1 - line.box.midY) * height))
                        continue
                    }
                }
            }
            guard isQQNumber(line.text), line.box.minX < 0.55 else { continue }
            let number = line.text.replacingOccurrences(of: " ", with: "")
            // 昵称是 QQ 号正上方同列最近的一行
            var best: (index: Int, line: TextLine)?
            for (j, candidate) in sorted.enumerated() where j != index {
                let gap = candidate.box.midY - line.box.midY
                guard gap > 0.008, gap < 0.04,
                      abs(candidate.box.minX - line.box.minX) < 0.06,
                      candidate.box.minX < 0.55,
                      isNickname(candidate.text),
                      !usedNickname.contains(j)
                else { continue }
                if best == nil
                    || candidate.box.midY < best!.line.box.midY {
                    best = (j, candidate)
                }
            }
            guard let nickname = best else { continue }
            usedNickname.insert(nickname.index)
            let centerY = (1 - (nickname.line.box.midY + line.box.midY) / 2)
                * height
            pairs.append((nickname.line, number, centerY))
        }
        guard !pairs.isEmpty else { return [] }
        pairs.sort { $0.centerY < $1.centerY }

        // 头像边长按行距推：QQ 列表头像约占行高六成；
        // 只有一对时按屏宽估。头像右边缘贴昵称左边，留一点间隔，
        // 不再用固定坐标裁（昵称列位置不同就裁到背景黑块）
        var spacings: [CGFloat] = []
        for i in 1..<pairs.count {
            spacings.append(pairs[i].centerY - pairs[i - 1].centerY)
        }
        let rowSpacing = median(spacings.filter { $0 > 0 })
        let side = min(max((rowSpacing ?? width * 0.17) * 0.62,
                           width * 0.07), width * 0.16)

        var seenNumbers: Set<String> = []
        var items: [BatchItem] = []
        for pair in pairs {
            guard seenNumbers.insert(pair.number).inserted else { continue }
            let avatarRight = pair.name.box.minX * width - width * 0.025
            var avatar: UIImage?
            // 昵称太靠左、左边放不下头像就不裁，用默认头像
            if avatarRight - side >= width * 0.01 {
                let rect = CGRect(x: avatarRight - side,
                                  y: pair.centerY - side / 2,
                                  width: side, height: side)
                if let cropped = crop(cg, rect: rect),
                   !isBlankCrop(cropped) {
                    avatar = cropped
                }
            }
            items.append(BatchItem(name: pair.name.text, avatar: avatar))
        }
        return items
    }

    // 裁到纯色背景（黑块）不算头像：缩到 16×16 看亮度有没有变化，
    // 几乎没变化就是背景，返回 true 让上层用默认头像
    private static func isBlankCrop(_ image: UIImage) -> Bool {
        guard let cg = image.cgImage else { return true }
        let size = 16
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        guard let context = CGContext(
            data: &pixels, width: size, height: size,
            bitsPerComponent: 8, bytesPerRow: size * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        context.draw(cg, in: CGRect(x: 0, y: 0, width: size, height: size))
        var luminances: [Double] = []
        for i in stride(from: 0, to: pixels.count, by: 4) {
            luminances.append((Double(pixels[i]) * 0.299
                               + Double(pixels[i + 1]) * 0.587
                               + Double(pixels[i + 2]) * 0.114) / 255)
        }
        guard !luminances.isEmpty else { return true }
        let mean = luminances.reduce(0, +) / Double(luminances.count)
        let variance = luminances.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
            / Double(luminances.count)
        return variance.squareRoot() < 0.015
    }

    // 微信切换账号页：每张卡片左边头像，右边上面名字（大字）、下面微信号（小字）。
    // 按「大字行 + 紧跟下方同列小字行」配对，只留名字，微信号整行丢掉；
    // 实测 1290 宽截图：名字左约 300、头像左约 120、头像边长约 145。
    private static func recognizeSwitchAccount(lines: [TextLine],
                                               cg: CGImage) -> [BatchItem] {
        let width = CGFloat(cg.width), height = CGFloat(cg.height)
        // 名字/微信号都在头像右边同一列；当前使用在卡片最右边，不进来
        let candidates = lines
            .filter { $0.box.minX > 0.14 && $0.box.minX < 0.36 }
            .sorted { $0.box.midY > $1.box.midY }
        guard candidates.count >= 2 else { return [] }

        // 配对只看几何：卡片内名字到微信号行距约 0.029，卡片之间约 0.075。
        // 不看字高比——中文名/数字名与英文微信号的 OCR 框高接近，
        // 之前要求名字框高大 5% 会配不上对，整页掉进列表逻辑出 10 个
        var names: [(line: TextLine, centerY: CGFloat)] = []
        var index = 0
        while index < candidates.count {
            let line = candidates[index]
            if index + 1 < candidates.count {
                let next = candidates[index + 1]
                let gap = line.box.midY - next.box.midY
                if gap > 0.01, gap < 0.045,
                   abs(line.box.minX - next.box.minX) < 0.05 {
                    // 头像中心约在名字与微信号两行中间
                    let centerY = (1 - (line.box.midY + next.box.midY) / 2) * height
                    names.append((line, centerY))
                    index += 2 // 微信号那行跳过
                    continue
                }
            }
            index += 1
        }
        // 配不上对就返回空，不按字号猜——猜会把微信号也带进来
        guard !names.isEmpty,
              let medianMinX = median(names.map { $0.line.box.minX })
        else { return [] }

        let side = width * 0.115
        let avatarX = medianMinX * width - width * 0.027 - side
        var seen: Set<String> = []
        var items: [BatchItem] = []
        for name in names {
            let key = name.line.text.lowercased()
                .replacingOccurrences(of: " ", with: "")
            guard !key.isEmpty, seen.insert(key).inserted else { continue }
            let rect = CGRect(x: avatarX, y: name.centerY - side / 2,
                              width: side, height: side)
            items.append(BatchItem(name: name.line.text,
                                   avatar: crop(cg, rect: rect)))
        }
        return items
    }

    // 微信名一般是资料页上部字号最大的一行；排除微信号/地区/按钮等固定文案
    private static func pickName(from observations: [VNRecognizedTextObservation]) -> String? {
        let bannedExact: Set<String> = [
            "微信", "通讯录", "发现", "我", "发消息", "音视频通话", "朋友圈",
            "更多信息", "个人相册", "我的名片", "支付", "收藏", "卡包",
            "表情", "设置", "服务", "状态", "添加朋友", "添加到通讯录",
            "设置备注和标签", "朋友权限", "加入黑名单", "删除联系人",
            "关闭", "管理", "当前使用"
        ]
        let bannedContains = [
            "微信号", "地区", "个性签名", "电话号码", "视频号", "拍一拍",
            "备注", "标签", "wxid_", "仅聊天", "不让他看", "不看他",
            "轻触头像", "切换账号"
        ]

        struct Candidate { var text: String; var score: Double; var midY: CGFloat }
        var candidates: [Candidate] = []

        for obs in observations {
            guard let top = obs.topCandidates(1).first, top.confidence > 0.3 else { continue }
            var text = top.string.trimmingCharacters(in: .whitespacesAndNewlines)
            // 去掉名字前可能误识别的符号
            while let first = text.first, "·•|<>《》".contains(first) {
                text.removeFirst()
                text = text.trimmingCharacters(in: .whitespaces)
            }
            guard (1...24).contains(text.count) else { continue }
            guard !bannedExact.contains(text) else { continue }
            guard !bannedContains.contains(where: { text.contains($0) }) else { continue }
            // 时间、日期、纯数字/符号不是名字
            if text.range(of: #"^\d{1,2}:\d{2}$"#, options: .regularExpression) != nil { continue }
            if text.range(of: #"^[\d\s\.\-%/]+$"#, options: .regularExpression) != nil { continue }

            let box = obs.boundingBox // Vision 坐标：原点左下，y 越大越靠上
            // 字号（框高）权重最高，其次靠上位置
            var score = Double(box.height) * 120
            score += box.midY > 0.55 ? Double(box.midY - 0.55) * 20 : -20
            score += Double(min(text.count, 10)) * 0.2
            candidates.append(Candidate(text: text, score: score, midY: box.midY))
        }

        // 优先上半部分（资料页名字在上部），没有再放宽到全图
        let upper = candidates.filter { $0.midY > 0.45 }
        return (upper.isEmpty ? candidates : upper).max { $0.score < $1.score }?.text
    }

    // 头像裁剪：先找人脸扩成方形，其次找上部方形框，最后按资料页常见位置兜底
    private static func cropAvatar(from cg: CGImage,
                                   faces: [VNFaceObservation],
                                   rectangles: [VNRectangleObservation]) -> UIImage? {
        let width = CGFloat(cg.width), height = CGFloat(cg.height)

        func cropSquare(centerX: CGFloat, centerY: CGFloat, side: CGFloat) -> UIImage? {
            let s = min(side, width, height)
            let x = min(max(centerX - s / 2, 0), width - s)
            let y = min(max(centerY - s / 2, 0), height - s)
            guard let cropped = cg.cropping(to: CGRect(x: x, y: y, width: s, height: s))
            else { return nil }
            return UIImage(cgImage: cropped)
        }
        // Vision 归一化框（原点左下）转像素中心点（原点左上）
        func center(of box: CGRect) -> (x: CGFloat, y: CGFloat) {
            (box.midX * width, (1 - box.midY) * height)
        }

        if let face = faces.max(by: {
            $0.boundingBox.width * $0.boundingBox.height
                < $1.boundingBox.width * $1.boundingBox.height
        }) {
            let box = face.boundingBox
            let c = center(of: box)
            let side = max(box.width * width, box.height * height) * 2.3
            if let image = cropSquare(centerX: c.x, centerY: c.y, side: side) {
                return image
            }
        }

        // 资料页头像是上部偏左的方形图
        let squares = rectangles.filter { obs in
            let box = obs.boundingBox
            let pixelAspect = (box.width * width) / max(box.height * height, 1)
            return box.midY > 0.55 && box.minX < 0.45
                && box.width > 0.07 && box.width < 0.38
                && pixelAspect > 0.75 && pixelAspect < 1.33
        }
        if let rect = squares.max(by: {
            $0.boundingBox.width * $0.boundingBox.height
                < $1.boundingBox.width * $1.boundingBox.height
        }) {
            let box = rect.boundingBox
            let c = center(of: box)
            let side = max(box.width * width, box.height * height)
            if let image = cropSquare(centerX: c.x, centerY: c.y, side: side) {
                return image
            }
        }

        // 兜底：微信资料页头像常见位置（左上）
        let side = width * 0.20
        return cropSquare(centerX: width * 0.045 + side / 2,
                          centerY: height * 0.09 + side / 2,
                          side: side)
    }
}

// MARK: - 添加账号（截图识别：单人资料 / 群网格 / 通讯录批量；相册选头像 + 填名字）

// 批量识别预览候选：默认全选，已有同名默认不选并标「已存在」
private struct BatchAccountCandidate: Identifiable {
    let id = UUID()
    var name: String
    var avatar: UIImage?
    var selected: Bool
    var exists: Bool
}

struct AddAccountView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var name = ""
    @State private var picked: PhotosPickerItem?
    @State private var pickedImage: UIImage?
    @State private var screenshotItem: PhotosPickerItem?
    @State private var showScreenshotPicker = false
    @State private var recognizing = false
    @State private var recognizeMessage: String?
    @State private var batchCandidates: [BatchAccountCandidate] = []
    @State private var platform = "微信"
    @Namespace private var platformNamespace

    private var selectedBatchCount: Int {
        batchCandidates.filter { $0.selected }.count
    }

    // 账号类型胶囊分段：选中微信绿底白字、选中QQ黑底金字，底色滑动过去
    private func platformSegment(_ title: String, icon: String,
                                 background: Color, foreground: Color) -> some View {
        let selected = platform == title
        return Button {
            Haptics.tap()
            if platform != title {
                batchCandidates = []
                recognizeMessage = nil
            }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                platform = title
            }
        } label: {
            HStack(spacing: Tokens.spaceS) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundColor(selected ? foreground : .secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background {
                if selected {
                    Capsule()
                        .fill(background)
                        .matchedGeometryEffect(id: "platformPill", in: platformNamespace)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title)账号")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(spacing: 0) {
                        platformSegment("微信", icon: "bubble.left.and.bubble.right.fill",
                                        background: Color(red: 0.03, green: 0.76, blue: 0.38),
                                        foreground: .white)
                        platformSegment("QQ", icon: "person.crop.circle.fill",
                                        background: Color(red: 0.11, green: 0.11, blue: 0.12),
                                        foreground: Color(red: 0.83, green: 0.69, blue: 0.22))
                    }
                    .padding(4)
                    .background(Color(.tertiarySystemFill), in: Capsule())
                    .listRowInsets(EdgeInsets(top: Tokens.spaceS, leading: 0,
                                              bottom: Tokens.spaceS, trailing: 0))
                    .listRowBackground(Color.clear)
                } header: {
                    Text("账号类型")
                        .textCase(nil)
                }
                Section {
                    Button {
                        Haptics.tap()
                        showScreenshotPicker = true
                    } label: {
                        HStack(spacing: Tokens.spaceS) {
                            if recognizing {
                                ProgressView().scaleEffect(0.85)
                            } else {
                                Image(systemName: "text.viewfinder")
                            }
                            Text(recognizing ? "识别中…" : "上传\(platform)截图识别")
                                .font(.headline)
                        }
                        .foregroundColor(Tokens.primary(dark: colorScheme == .dark))
                    }
                    .disabled(recognizing)
                    .accessibilityLabel("上传\(platform)截图，识别\(platform)名和头像")
                    if let recognizeMessage {
                        Text(recognizeMessage)
                            .font(.caption).foregroundColor(.secondary)
                    }
                } footer: {
                    Text(platform == "QQ"
                        ? "截 QQ 账号管理页（昵称下面带 QQ 号那页），一张识别多个，勾选后批量添加。"
                        : "资料页截图识别一个；群聊天信息、通讯录、切换账号截图一张识别多个，勾选后批量添加。")
                }
                if !batchCandidates.isEmpty {
                    Section {
                        ForEach(batchCandidates.indices, id: \.self) { index in
                            let candidate = batchCandidates[index]
                            Button {
                                Haptics.tap()
                                batchCandidates[index].selected.toggle()
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    Image(systemName: candidate.selected
                                          ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .frame(width: 28)
                                        .foregroundColor(candidate.selected
                                            ? Tokens.primary(dark: colorScheme == .dark)
                                            : .secondary)
                                    if let avatar = candidate.avatar {
                                        // 微信头像圆角方，定死方框填图裁剪，不变形
                                        Color.clear.frame(width: 44, height: 44)
                                            .overlay { Image(uiImage: avatar).resizable().scaledToFill() }
                                            .clipped()
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    } else {
                                        DefaultAvatarView(size: 44, platform: platform)
                                    }
                                    Text(candidate.name)
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Spacer()
                                    if candidate.exists {
                                        Text("已存在")
                                            .font(.caption.weight(.semibold))
                                            .foregroundColor(Tokens.warnColor(level: 1, dark: colorScheme == .dark))
                                            .padding(.horizontal, Tokens.spaceS)
                                            .padding(.vertical, 3)
                                            .background(Tokens.warnBackground(level: 1, dark: colorScheme == .dark), in: Capsule())
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(candidate.name)\(candidate.exists ? "，已存在" : "")")
                            .accessibilityAddTraits(candidate.selected ? .isSelected : [])
                        }
                    } header: {
                        HStack {
                            Text("识别到 \(batchCandidates.count) 个\(platform)号")
                            Spacer()
                            Button("全选") {
                                Haptics.tap()
                                for i in batchCandidates.indices {
                                    batchCandidates[i].selected = true
                                }
                            }
                            Button("取消全选") {
                                Haptics.tap()
                                for i in batchCandidates.indices {
                                    batchCandidates[i].selected = false
                                }
                            }
                        }
                        .font(.caption)
                        .textCase(nil)
                    } footer: {
                        Text("默认全选；已存在的默认没选，勾上会再加一个同名的。")
                    }
                    Section {
                        Button {
                            Haptics.success()
                            store.addAccountsBatch(
                                batchCandidates.filter { $0.selected }
                                    .map { (name: $0.name, image: $0.avatar) }, platform: platform)
                            dismiss()
                        } label: {
                            Text("添加所选 \(selectedBatchCount) 个账号")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .disabled(selectedBatchCount == 0)
                    }
                }
                if batchCandidates.isEmpty {
                Section {
                    HStack(spacing: Tokens.spaceL) {
                        if let pickedImage {
                            Color.clear.frame(width: 64, height: 64)
                                .overlay { Image(uiImage: pickedImage).resizable().scaledToFill() }
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        PhotosPicker(selection: $picked, matching: .images) {
                            Label("从相册选头像", systemImage: "photo.on.rectangle")
                        }
                    }
                    .padding(.vertical, Tokens.spaceXS)
                } header: {
                    Text("头像")
                        .textCase(nil)
                }
                Section {
                    TextField("\(platform)名", text: $name)
                } header: {
                    Text("名字")
                        .textCase(nil)
                }
                }
            }
            .scrollContentBackground(.hidden)
            .pageBackground()
            .navigationTitle("添加账号")
            .keyboardDismissible()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if batchCandidates.isEmpty {
                    Button("保存") {
                        Haptics.tap()
                        store.addAccount(name: name, image: pickedImage, platform: platform)
                        dismiss()
                    }
                    .disabled(recognizing
                              || name.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .photosPicker(isPresented: $showScreenshotPicker,
                          selection: $screenshotItem, matching: .images)
            .onChange(of: picked) { item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run { pickedImage = image }
                    }
                }
            }
            .onChange(of: screenshotItem) { item in
                guard let item else { return }
                Task { @MainActor in
                    recognizing = true
                    recognizeMessage = nil
                    batchCandidates = []
                    defer { recognizing = false }
                    guard let data = try? await item.loadTransferable(type: Data.self) else {
                        recognizeMessage = "截图读不出来，换一张试试，或手动填名字选头像"
                        return
                    }
                    // OCR 在后台跑，界面不卡
                    let result = await ProfileScreenshotRecognizer.recognize(data: data, platform: platform)
                    if platform == "QQ", result.batch.isEmpty {
                        recognizeMessage = "没认到 QQ 号，请截 QQ 账号管理页（昵称下面带 QQ 号那页）"
                        return
                    }
                    // QQ 只认账号管理页：其他页面截图直接报错
                    let junkNames: Set<String> = ["联系人", "分组", "好友", "群聊", "频道",
                        "机器人", "设备", "群聊成员", "默认排序", "搜索", "特别关心",
                        "群主/管理员", "消息", "在线"]
                    if result.batch.contains(where: { junkNames.contains($0.name) }) {
                        recognizeMessage = platform == "QQ" ? "这张不是账号管理页截图，QQ 请截账号管理页" : "这张截图识别不了，请截资料页、群成员或通讯录"
                        return
                    }
                    // 群网格 / 通讯录列表：进预览勾选，已有同名默认不选
                    if result.batch.count >= 2 || (platform == "QQ" && !result.batch.isEmpty) {
                        // 已存在模糊匹配：OCR 常把 0/O、1/l/I 看混，名字尾巴带省略号/符号/表情也对不上
                        func accountKey(_ name: String) -> String {
                            var s = name.lowercased()
                                .applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? name.lowercased()
                            // 易混字统一：0→o，1/l→i
                            s = s.replacingOccurrences(of: "0", with: "o")
                                .replacingOccurrences(of: "1", with: "i")
                                .replacingOccurrences(of: "l", with: "i")
                            let drop = CharacterSet.whitespacesAndNewlines
                                .union(.punctuationCharacters).union(.symbols)
                                .union(.nonBaseCharacters).union(.controlCharacters)
                            return String(s.unicodeScalars.filter { !drop.contains($0) })
                        }
                        func editDistanceOne(_ a: String, _ b: String) -> Bool {
                            let x = Array(a), y = Array(b)
                            guard abs(x.count - y.count) <= 1 else { return false }
                            var i = 0, j = 0, edits = 0
                            while i < x.count, j < y.count {
                                if x[i] == y[j] { i += 1; j += 1; continue }
                                edits += 1
                                if edits > 1 { return false }
                                if x.count == y.count { i += 1; j += 1 }
                                else if x.count > y.count { i += 1 }
                                else { j += 1 }
                            }
                            return edits + (x.count - i) + (y.count - j) <= 1
                        }
                        let existingKeys = store.accounts.map { accountKey($0.name) }
                            .filter { !$0.isEmpty }
                        batchCandidates = result.batch.map { item in
                            let key = accountKey(item.name)
                            let exists = !key.isEmpty && existingKeys.contains { other in
                                other == key
                                    || (min(other.count, key.count) >= 2
                                        && (other.contains(key) || key.contains(other)))
                                    || (min(other.count, key.count) >= 3
                                        && editDistanceOne(other, key))
                            }
                            return BatchAccountCandidate(name: item.name,
                                                         avatar: item.avatar,
                                                         selected: !exists,
                                                         exists: exists)
                        }
                        let existsCount = batchCandidates.filter { $0.exists }.count
                        Haptics.success()
                        recognizeMessage = existsCount > 0
                            ? "识别到 \(batchCandidates.count) 个，其中 \(existsCount) 个已存在默认没选，勾好点添加"
                            : "识别到 \(batchCandidates.count) 个，勾好点添加"
                        return
                    }
                    if let foundName = result.name { name = foundName }
                    if let avatar = result.avatar { pickedImage = avatar }
                    switch (result.name != nil, result.avatar != nil) {
                    case (true, true):
                        Haptics.success()
                        recognizeMessage = "识别好了，名字和头像不对可以直接改"
                    case (true, false):
                        recognizeMessage = "名字识别好了，头像没裁到，点下面从相册选"
                    case (false, true):
                        recognizeMessage = "头像裁好了，名字没识别出来，手动填一下"
                    case (false, false):
                        recognizeMessage = "没识别出来，换一张资料页截图，或手动填名字选头像"
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 添加游戏：App Store 搜索选图标名字 + 手动添加兜底

struct AddGameView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    var accountID: UUID
    @State private var keyword = ""
    @State private var results: [AppStoreApp] = []
    @State private var searching = false
    @State private var errorText: String?
    @State private var searched = false
    @State private var daysText = ""
    @State private var useCustomDate = false
    @State private var customDate = Date()
    @State private var manualName = ""
    @State private var searchTask: Task<Void, Never>?

    var daysAgo: Int { max(0, Int(daysText) ?? 0) }
    // 添加不算记录：没填天数、没选日期就是未记录，不记成今天
    var noRecord: Bool {
        !useCustomDate && daysText.trimmingCharacters(in: .whitespaces).isEmpty
    }
    // 选了自定义日期就按日期存，没选就按多少天前算
    var lastLoginDate: Date {
        if useCustomDate { return min(customDate, Date()) }
        return Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    CapsuleSegmentedPicker(useCustomDate: $useCustomDate)
                        .listRowInsets(EdgeInsets(top: Tokens.spaceS, leading: Tokens.spaceL,
                                                  bottom: Tokens.spaceS, trailing: Tokens.spaceL))
                    if useCustomDate {
                        DatePicker("登录日期时间", selection: $customDate,
                                   in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                    } else {
                        HStack {
                            Text("多少天前登录")
                            Spacer()
                            TextField("空着", text: $daysText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 70)
                            Text("天（空着=未记录，0=今天）").foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("最后登录时间")
                        .textCase(nil)
                }
                Section {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                        TextField("输入游戏名，比如：王者荣耀", text: $keyword)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .onSubmit { runSearch() }
                            .onChange(of: keyword) { _ in scheduleSearch() }
                        if searching { ProgressView() }
                    }
                    if let errorText {
                        Text(errorText).font(.subheadline).foregroundColor(.red)
                    } else if searched && results.isEmpty && !searching {
                        Text("没搜到，换个名字试试，或者用下面手动添加").font(.subheadline).foregroundColor(.secondary)
                    }
                } header: {
                    Text("从 App Store 搜游戏")
                        .textCase(nil)
                }
                if !results.isEmpty {
                    Section {
                        ForEach(results) { app in
                            let added = store.containsGame(accountID: accountID, name: app.trackName)
                            Button {
                                Haptics.tap()
                                store.addGame(accountID: accountID, name: app.trackName,
                                              iconURL: app.artworkUrl100, lastLogin: lastLoginDate, noRecord: noRecord)
                                dismiss()
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    GameIconView(name: app.trackName, iconURL: app.artworkUrl100, size: 48)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(app.trackName).font(.headline).foregroundColor(.primary).lineLimit(1)
                                        if let artist = app.artistName {
                                            Text(artist).font(.caption).foregroundColor(.secondary).lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if added {
                                        Text("已添加").font(.caption.bold()).foregroundColor(.secondary)
                                    } else {
                                        Image(systemName: "plus.circle.fill").foregroundColor(Tokens.primary(dark: colorScheme == .dark))
                                    }
                                }
                            }
                            .disabled(added)
                        }
                    } header: {
                        Text("点一个就添加")
                            .textCase(nil)
                    }
                }
                Section {
                    TextField("游戏名", text: $manualName)
                    Button("手动添加") {
                        Haptics.tap()
                        let n = manualName.trimmingCharacters(in: .whitespaces)
                        guard !n.isEmpty else { return }
                        store.addGame(accountID: accountID, name: n, iconURL: nil, lastLogin: lastLoginDate, noRecord: noRecord)
                        dismiss()
                    }
                    .disabled(manualName.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: {
                    Text("搜不到就手动添加")
                        .textCase(nil)
                }
            }
            .cardList()
            .pageBackground()
            .navigationTitle("添加游戏")
            .keyboardDismissible()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
            .onDisappear { searchTask?.cancel() }
        }
        .navigationViewStyle(.stack)
    }

    func scheduleSearch() {
        searchTask?.cancel()
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { results = []; searched = false; errorText = nil; return }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            if Task.isCancelled { return }
            await doSearch(kw)
        }
    }
    func runSearch() {
        searchTask?.cancel()
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { return }
        searchTask = Task { await doSearch(kw) }
    }
    @MainActor
    func doSearch(_ kw: String) async {
        searching = true
        errorText = nil
        do {
            results = try await AppStoreSearch.search(kw)
            searched = true
        } catch {
            if !Task.isCancelled {
                errorText = "搜索失败，检查一下网络，或者用下面手动添加"
                results = []
                searched = true
            }
        }
        searching = false
    }
}

// MARK: - 修改某个游戏的最后登录时间（自定义日期时间）

struct EditGameTimeView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var accountID: UUID
    var game: GameItem
    @State private var date: Date

    init(accountID: UUID, game: GameItem) {
        self.accountID = accountID
        self.game = game
        _date = State(initialValue: game.lastLogin)
    }

    var previewDays: Int { GameItem.daysAgo(since: date) }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(spacing: Tokens.spaceM) {
                        GameIconView(name: game.name, iconURL: game.iconURL, size: 44)
                        VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                            Text(game.name).font(.headline)
                            Text("改完是：\(GameItem.elapsedText(since: date))")
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, Tokens.spaceXS)
                }
                Section {
                    DatePicker("日期时间", selection: $date,
                               in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    Button("设为现在") { date = Date() }
                } header: {
                    Text("最后登录时间")
                        .textCase(nil)
                }
            }
            .scrollContentBackground(.hidden)
            .pageBackground()
            .navigationTitle("修改时间")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        Haptics.success()
                        store.setLastLogin(accountID: accountID, gameID: game.id, date: date)
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 一键记录：微信号和游戏一起选，所选号 × 所选游戏全部记为现在

struct PickedGame: Identifiable {
    var name: String
    var iconURL: String?
    var id: String { name }
}

struct OneTapRecordView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var selectedAccounts: Set<UUID> = []
    @State private var selectedGames: Set<String> = []
    // 选游戏区域的本地搜索词，只过滤显示，不动已勾选的游戏
    @State private var gameFilter = ""
    // 游戏清单缓存：打开时算一次，只列已有游戏，不每帧全量汇总
    @State private var gameList: [(name: String, iconURL: String?, accountCount: Int, maxDaysAgo: Int)] = []
    private func refreshGameList() {
        gameList = store.allGameSummaries
        refreshFilteredGameList()
    }
    var allAccountsSelected: Bool {
        !store.accounts.isEmpty && selectedAccounts.count == store.accounts.count
    }
    // 搜索过滤后的游戏清单缓存：搜索词/清单变化时算一次，
    // body 多处读取不反复过滤；已勾选状态保留在 selectedGames 里
    @State private var filteredGameList: [(name: String, iconURL: String?, accountCount: Int, maxDaysAgo: Int)] = []
    private func refreshFilteredGameList() {
        let query = gameFilter.trimmingCharacters(in: .whitespaces)
        filteredGameList = query.isEmpty
            ? gameList
            : gameList.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }
    var allGamesSelected: Bool {
        !filteredGameList.isEmpty
            && filteredGameList.allSatisfy { selectedGames.contains($0.name) }
    }
    var canRecord: Bool { !selectedAccounts.isEmpty && !selectedGames.isEmpty }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                List {
                    Section {
                        ForEach(store.accounts) { account in
                            Button {
                                Haptics.tap()
                                if selectedAccounts.contains(account.id) {
                                    selectedAccounts.remove(account.id)
                                } else {
                                    selectedAccounts.insert(account.id)
                                }
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    checkmark(selectedAccounts.contains(account.id))
                                    AvatarView(account: account, size: 44)
                                    VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                        HStack(spacing: Tokens.spaceS) {
                                            Text(account.name).font(.headline)
                                                .foregroundColor(.primary).lineLimit(1)
                                            if account.isLowCredit { LowCreditChip() }
                                            if account.isSocialRestricted { SocialRestrictedChip() }
                                        }
                                        Text("\(account.games.count) 个游戏")
                                            .font(.subheadline).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, Tokens.spaceXS)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(account.name)\(account.isLowCredit ? "，信用分不足" : "")\(account.isSocialRestricted ? "，限制所有社交" : "")，\(selectedAccounts.contains(account.id) ? "已勾选" : "未勾选")")
                        }
                    } header: {
                        sectionHeader(title: "选微信号（默认全选，没登的取消勾选 · 已选 \(selectedAccounts.count)）",
                                      allSelected: allAccountsSelected,
                                      showToggle: !store.accounts.isEmpty) {
                            selectedAccounts = allAccountsSelected ? [] : Set(store.accounts.map(\.id))
                        }
                    }

                    Section {
                        // 选游戏搜索框：输入过滤游戏列表，勾选状态保留
                        HStack(spacing: Tokens.spaceS) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.secondary)
                            TextField("搜索游戏", text: $gameFilter)
                                .submitLabel(.search)
                                .autocorrectionDisabled()
                            if !gameFilter.isEmpty {
                                SearchClearButton { gameFilter = "" }
                            }
                        }
                        .padding(.horizontal, Tokens.spaceM)
                        .frame(height: 40)
                        .background(Color.secondary.opacity(0.12), in: Capsule())
                        .animation(.spring(response: 0.32, dampingFraction: 0.55),
                                   value: gameFilter.isEmpty)
                        .listRowSeparator(.hidden)

                        if gameList.isEmpty {
                            Text("还没有游戏，先回首页用一键添加游戏添加")
                                .font(.subheadline).foregroundColor(.secondary)
                        } else if filteredGameList.isEmpty {
                            Text("没有搜到这个游戏")
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        ForEach(filteredGameList, id: \.name) { game in
                            Button {
                                Haptics.tap()
                                if selectedGames.contains(game.name) {
                                    selectedGames.remove(game.name)
                                } else {
                                    selectedGames.insert(game.name)
                                }
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    checkmark(selectedGames.contains(game.name))
                                    GameIconView(name: game.name, iconURL: game.iconURL, size: 44)
                                    VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                        Text(game.name).font(.headline)
                                            .foregroundColor(.primary).lineLimit(1)
                                        Text("\(game.accountCount) 个号有这个游戏 · 最久 \(game.maxDaysAgo) 天没玩")
                                            .font(.subheadline)
                                            .foregroundColor(Tokens.warnColor(
                                                level: game.maxDaysAgo >= 30 ? 2
                                                    : (game.maxDaysAgo > 15 ? 1 : 0),
                                                dark: colorScheme == .dark))
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, Tokens.spaceXS)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(game.name)，\(selectedGames.contains(game.name) ? "已勾选" : "未勾选")")
                        }
                    } header: {
                        sectionHeader(title: "选游戏（已选 \(selectedGames.count)）",
                                      allSelected: allGamesSelected,
                                      showToggle: !filteredGameList.isEmpty) {
                            // 全选/取消全选只作用于当前搜索结果，其他已勾选保留
                            if allGamesSelected {
                                selectedGames.subtract(filteredGameList.map(\.name))
                            } else {
                                selectedGames.formUnion(filteredGameList.map(\.name))
                            }
                        }
                    }

                }
                .cardList()

                // 底部：将记录 N 个号 × M 个游戏，点记录一键全部更新为现在
                VStack(spacing: Tokens.spaceS) {
                    Text(canRecord
                         ? "将记录 \(selectedAccounts.count) 个号 × \(selectedGames.count) 个游戏"
                         : (selectedAccounts.isEmpty
                            ? "没选微信号，勾上登了的号"
                            : "将记录 \(selectedAccounts.count) 个号，再选这次活动游戏"))
                        .font(.subheadline.bold())
                        .foregroundColor(canRecord ? .primary : .secondary)
                    Button {
                        Haptics.success()
                        let games = gameList
                            .filter { selectedGames.contains($0.name) }
                            .map { (name: $0.name, iconURL: $0.iconURL) }
                        store.recordAccountsGames(accountIDs: selectedAccounts, games: games)
                        dismiss()
                    } label: {
                        Text(canRecord
                             ? "记录（\(selectedAccounts.count) 个号 × \(selectedGames.count) 个游戏）"
                             : "记录")
                            .font(.headline)
                            .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Tokens.spaceM)
                            .primaryGlass(kind: .rounded(Tokens.buttonRadius), enabled: canRecord)
                    }
                    .buttonStyle(PressSpringButtonStyle())
                    .disabled(!canRecord)
                }
                .padding(.horizontal, Tokens.pageMargin)
                .padding(.vertical, Tokens.spaceM)
                .background(Tokens.cardBackground(dark: colorScheme == .dark))
            }
            .pageBackground()
            .navigationTitle("一键记录")
            .keyboardDismissible()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
            .onChange(of: gameFilter) { _ in refreshFilteredGameList() }
            .onAppear {
                // 回归活动场景：打开时微信号默认全选，没登录领取的取消勾选即可；
                // 游戏不默认选，由用户选这次活动的游戏
                selectedAccounts = Set(store.accounts.map(\.id))
                selectedGames = []
                gameFilter = ""
                refreshGameList()
            }
        }
        .navigationViewStyle(.stack)
    }

    func checkmark(_ picked: Bool) -> some View {
        Image(systemName: picked ? "checkmark.circle.fill" : "circle")
            .font(.title3)
            .foregroundColor(picked ? Tokens.primary(dark: colorScheme == .dark) : .secondary)
    }

    func sectionHeader(title: String, allSelected: Bool, showToggle: Bool,
                       toggle: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .textCase(nil)
            Spacer()
            if showToggle {
                Button(allSelected ? "取消全选" : "全选") {
                    Haptics.tap()
                    toggle()
                }
                .font(.subheadline.bold())
                .textCase(nil)
            }
        }
    }


}

// MARK: - 一键添加游戏：选一个游戏，一键加到所选所有微信号

struct OneTapAddGameView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var keyword = ""
    @State private var results: [AppStoreApp] = []
    @State private var searching = false
    @State private var errorText: String?
    @State private var searched = false
    @State private var picked: PickedGame?
    @State private var manualName = ""
    @State private var selectedAccounts: Set<UUID> = []
    @State private var daysText = ""
    @State private var useCustomDate = false
    @State private var customDate = Date()
    @State private var resultText: String?
    @State private var searchTask: Task<Void, Never>?

    // 要添加的游戏：手动填了名字就用手动的，没填用 App Store 点选的
    var gameName: String {
        let manual = manualName.trimmingCharacters(in: .whitespacesAndNewlines)
        return manual.isEmpty ? (picked?.name ?? "") : manual
    }
    var gameIconURL: String? {
        manualName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? picked?.iconURL : nil
    }
    var daysAgo: Int { max(0, Int(daysText) ?? 0) }
    // 添加不算记录：没填天数、没选日期就是未记录，不记成今天
    var noRecord: Bool {
        !useCustomDate && daysText.trimmingCharacters(in: .whitespaces).isEmpty
    }
    var lastLoginDate: Date {
        if useCustomDate { return min(customDate, Date()) }
        return Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
    }
    var allAccountsSelected: Bool {
        !store.accounts.isEmpty && selectedAccounts.count == store.accounts.count
    }
    // 所选号里，已经有这个游戏的会跳过、没有的会添加
    var skipCount: Int {
        guard !gameName.isEmpty else { return 0 }
        return store.accounts.filter {
            selectedAccounts.contains($0.id) && $0.games.contains { $0.name == gameName }
        }.count
    }
    var addCount: Int { selectedAccounts.count - skipCount }
    var canAdd: Bool { !gameName.isEmpty && !selectedAccounts.isEmpty }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                List {
                    Section {
                        HStack {
                            Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                            TextField("输入游戏名，比如：和平精英", text: $keyword)
                                .autocorrectionDisabled()
                                .submitLabel(.search)
                                .onSubmit { runSearch() }
                                .onChange(of: keyword) { _ in scheduleSearch() }
                            if searching { ProgressView() }
                        }
                        if let errorText {
                            Text(errorText).font(.subheadline).foregroundColor(.red)
                        } else if searched && results.isEmpty && !searching {
                            Text("没搜到，换个名字试试，或者用下面手动填").font(.subheadline).foregroundColor(.secondary)
                        }
                        ForEach(results) { app in
                            let isPicked = picked?.name == app.trackName
                                && manualName.trimmingCharacters(in: .whitespaces).isEmpty
                            Button {
                                Haptics.tap()
                                picked = PickedGame(name: app.trackName, iconURL: app.artworkUrl100)
                                manualName = ""
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    checkmark(isPicked)
                                    GameIconView(name: app.trackName, iconURL: app.artworkUrl100, size: 44)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(app.trackName).font(.headline)
                                            .foregroundColor(.primary).lineLimit(1)
                                        if let artist = app.artistName {
                                            Text(artist).font(.caption)
                                                .foregroundColor(.secondary).lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if isPicked {
                                        Text("已选").font(.caption.bold()).foregroundColor(.primary)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(app.trackName)，\(isPicked ? "已选" : "未选")")
                        }
                        HStack(spacing: Tokens.spaceM) {
                            Image(systemName: "pencil").foregroundColor(.secondary)
                            TextField("搜不到就手动填游戏名", text: $manualName)
                                .autocorrectionDisabled()
                        }
                        if !gameName.isEmpty {
                            HStack(spacing: Tokens.spaceM) {
                                GameIconView(name: gameName, iconURL: gameIconURL, size: 36)
                                Text("将添加：\(gameName)").font(.subheadline.bold())
                                Spacer()
                            }
                        }
                    } header: {
                        Text("选游戏（从 App Store 搜，点一个选上）")
                            .textCase(nil)
                    }

                    Section {
                        if store.accounts.isEmpty {
                            Text("还没有账号，先回首页添加账号")
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        ForEach(store.accounts) { account in
                            let alreadyHas = !gameName.isEmpty
                                && account.games.contains { $0.name == gameName }
                            Button {
                                Haptics.tap()
                                if selectedAccounts.contains(account.id) {
                                    selectedAccounts.remove(account.id)
                                } else {
                                    selectedAccounts.insert(account.id)
                                }
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    checkmark(selectedAccounts.contains(account.id))
                                    AvatarView(account: account, size: 44)
                                    VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                        HStack(spacing: Tokens.spaceS) {
                                            Text(account.name).font(.headline)
                                                .foregroundColor(.primary).lineLimit(1)
                                            if account.isLowCredit { LowCreditChip() }
                                            if account.isSocialRestricted { SocialRestrictedChip() }
                                        }
                                        Text(alreadyHas ? "已有这个游戏，会跳过" : "\(account.games.count) 个游戏")
                                            .font(.subheadline)
                                            .foregroundColor(alreadyHas ? Tokens.warnColor(level: 1, dark: colorScheme == .dark) : .secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, Tokens.spaceXS)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(account.name)\(account.isLowCredit ? "，信用分不足" : "")\(account.isSocialRestricted ? "，限制所有社交" : "")，\(selectedAccounts.contains(account.id) ? "已勾选" : "未勾选")")
                        }
                    } header: {
                        HStack {
                            Text("选微信号（默认全选，没要的取消勾选 · 已选 \(selectedAccounts.count)）")
                                .textCase(nil)
                            Spacer()
                            if !store.accounts.isEmpty {
                                Button(allAccountsSelected ? "取消全选" : "全选") {
                                    Haptics.tap()
                                    selectedAccounts = allAccountsSelected
                                        ? [] : Set(store.accounts.map(\.id))
                                }
                                .font(.subheadline.bold())
                                .textCase(nil)
                            }
                        }
                    }

                    Section {
                        CapsuleSegmentedPicker(useCustomDate: $useCustomDate)
                            .listRowInsets(EdgeInsets(top: Tokens.spaceS, leading: Tokens.spaceL,
                                                      bottom: Tokens.spaceS, trailing: Tokens.spaceL))
                        if useCustomDate {
                            DatePicker("登录日期时间", selection: $customDate,
                                       in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                                .environment(\.locale, Locale(identifier: "zh_CN"))
                        } else {
                            HStack {
                                Text("多少天前登录")
                                Spacer()
                                TextField("空着", text: $daysText)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 70)
                                Text("天（空着=未记录，0=今天）").foregroundColor(.secondary)
                            }
                        }
                    } header: {
                        Text("最后登录时间")
                            .textCase(nil)
                    }
                }
                .cardList()

                VStack(spacing: Tokens.spaceS) {
                    Text(summaryText)
                        .font(.subheadline.bold())
                        .foregroundColor(canAdd ? .primary : .secondary)
                        .multilineTextAlignment(.center)
                    Button {
                        Haptics.success()
                        let result = store.addGameToAccounts(
                            accountIDs: selectedAccounts, name: gameName,
                            iconURL: gameIconURL, lastLogin: lastLoginDate, noRecord: noRecord)
                        resultText = result.skipped > 0
                            ? "「\(gameName)」已加到 \(result.added) 个微信号，\(result.skipped) 个号已有这个游戏，已跳过。"
                            : "「\(gameName)」已加到 \(result.added) 个微信号。"
                    } label: {
                        Text(canAdd ? "添加（\(addCount) 个号）" : "添加")
                            .font(.headline)
                            .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Tokens.spaceM)
                            .primaryGlass(kind: .rounded(Tokens.buttonRadius), enabled: canAdd)
                    }
                    .buttonStyle(PressSpringButtonStyle())
                    .disabled(!canAdd)
                }
                .padding(.horizontal, Tokens.pageMargin)
                .padding(.vertical, Tokens.spaceM)
                .background(Tokens.cardBackground(dark: colorScheme == .dark))
            }
            .pageBackground()
            .navigationTitle("一键添加游戏")
            .keyboardDismissible()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
            .messageAlert("添加完成", message: $resultText, onOK: { dismiss() })
            .onAppear {
                // 默认全选微信号，没要的取消勾选即可
                selectedAccounts = Set(store.accounts.map(\.id))
            }
            .onDisappear { searchTask?.cancel() }
        }
        .navigationViewStyle(.stack)
    }

    var summaryText: String {
        if gameName.isEmpty { return "先选一个游戏" }
        if selectedAccounts.isEmpty { return "没选微信号，勾上要添加的号" }
        if skipCount > 0 {
            return "将把「\(gameName)」加到 \(addCount) 个号，\(skipCount) 个已有会跳过"
        }
        return "将把「\(gameName)」加到 \(addCount) 个号"
    }

    func checkmark(_ picked: Bool) -> some View {
        Image(systemName: picked ? "checkmark.circle.fill" : "circle")
            .font(.title3)
            .foregroundColor(picked ? Tokens.primary(dark: colorScheme == .dark) : .secondary)
    }

    func scheduleSearch() {
        searchTask?.cancel()
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { results = []; searched = false; errorText = nil; return }
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            if Task.isCancelled { return }
            await doSearch(kw)
        }
    }
    func runSearch() {
        searchTask?.cancel()
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { return }
        searchTask = Task { await doSearch(kw) }
    }
    @MainActor
    func doSearch(_ kw: String) async {
        searching = true
        errorText = nil
        do {
            results = try await AppStoreSearch.search(kw)
            searched = true
        } catch {
            if !Task.isCancelled {
                errorText = "搜索失败，检查一下网络，或者手动填游戏名"
                results = []
                searched = true
            }
        }
        searching = false
    }
}

// MARK: - CK 同步：微信「我的游戏」接口
// CK 是用户自己粘贴的登录凭证，只存本机钥匙串，不写死、不上传。
// 接口：GET https://game.weixin.qq.com/cgi-bin/gamecenterwap/getmygamelist
// 返回 data.my_game_list，每项 appitem{Name,IconURL,AppID} + 最近在玩时间字段（名不固定，健壮解析）。

struct CKCredential: Codable {
    var url: String
    var cookie: String?
    var session: String?
}

struct CKGame {
    var name: String
    var iconURL: String?
    var lastPlayed: Date?
    var scoreDesc: String? = nil
}

// CK 同步勾选候选：existingGameID 有值 = 这个号已添加，默认勾选更新时间；
// 没值 = 还没添加，用户勾上确认后才加入
struct CKSyncCandidate: Identifiable {
    let id = UUID()
    var game: CKGame
    var existingGameID: UUID?
    var isExisting: Bool { existingGameID != nil }
}

// 一次 CK 拉取结果：接口游戏候选 + App 已添加但接口查不到的游戏 id
struct CKSyncFetchResult {
    var candidates: [CKSyncCandidate]
    var unregisteredGameIDs: Set<UUID>
    // 地下城准确抗魔值没拿到的原因（拿到或没地下城时为 nil），同步弹窗附带显示
    var dnfExactError: String? = nil
}

// 一次单号同步的勾选页数据（sheet(item:) 用）
struct CKSyncSelection: Identifiable {
    let id = UUID()
    var accountID: UUID
    var accountName: String
    var candidates: [CKSyncCandidate]
    // 确认同步后标没注册的已添加游戏；取消勾选页不标记
    var unregisteredGameIDs: Set<UUID> = []
    var dnfExactError: String? = nil
}

enum CKError: LocalizedError {
    case noCK
    case badText
    case expired(String)
    case network(String)
    var errorDescription: String? {
        switch self {
        case .noCK: return "这个号还没存接口，先粘贴一次"
        case .badText: return "没认出链接，把整条链接或 cURL 完整粘贴进来"
        case .expired(let m): return "接口可能过期了，重新抓一次再粘贴（\(m)）"
        case .network(let m): return "同步失败，检查网络再试（\(m)）"
        }
    }
}

// 游戏同步 5 秒总时限：先回来的算数，超时直接报失败并取消在跑的请求。
// 不用 TaskGroup 竞速——组要等所有子任务结束才返回，网页兜底那种
// 不响应取消的会把报错拖住；这里超时先报，迟到的结果丢弃。
// 超时报 network 不报 expired：慢网不等于接口过期，
// 不误存「接口已失效」通知（单个号弹窗文案照旧提示可能过期）
func withGameSyncTimeout<T>(seconds: Double = 5,
                            timeoutError: @escaping () -> Error
                                = { CKError.network("同步超时（5秒）") },
                            _ operation: @escaping () async throws -> T)
    async throws -> T {
    try await withCheckedThrowingContinuation { cont in
        let lock = NSLock()
        var resumed = false
        func resume(_ result: Result<T, Error>) {
            lock.lock()
            if resumed { lock.unlock(); return }
            resumed = true
            lock.unlock()
            cont.resume(with: result)
        }
        let work = Task {
            do { resume(.success(try await operation())) }
            catch { resume(.failure(error)) }
        }
        Task {
            try? await Task.sleep(
                nanoseconds: UInt64(seconds * 1_000_000_000))
            work.cancel()
            resume(.failure(timeoutError()))
        }
    }
}

// 钥匙串存取：每个微信号一条，service 固定，account 用微信号 id
enum CKStore {
    private static let service = "com.kiko.gamelogin.ck"

    static func save(_ credential: CKCredential, accountID: UUID) throws {
        let data = try JSONEncoder().encode(credential)
        delete(accountID: accountID)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CKError.network("钥匙串保存失败 \(status)")
        }
    }

    static func load(accountID: UUID) -> CKCredential? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(CKCredential.self, from: data)
    }

    static func delete(accountID: UUID) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum CKParser {
    // 从粘贴文本提取：整条 getmygamelist 链接，或 cURL（含 Cookie / x-wxgame-session 头）
    static func parse(_ text: String) throws -> CKCredential {
        let urlPattern = #"https://game\.weixin\.qq\.com[^\s'"\\]+"#
        guard let regex = try? NSRegularExpression(pattern: urlPattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(m.range, in: text) else {
            throw CKError.badText
        }
        var urlString = String(text[range])
        // 粘的是 profile_game.html 页面链接时，换成接口路径，参数保留
        if urlString.contains("profile_game.html") {
            urlString = urlString.replacingOccurrences(
                of: "/cgi-bin/h5/static/profile_v1/profile_game.html",
                with: "/cgi-bin/gamecenterwap/getmygamelist")
        }
        guard urlString.contains("getmygamelist") else { throw CKError.badText }
        if !urlString.contains("only_subscribe") {
            urlString += (urlString.contains("?") ? "&" : "?")
                + "only_subscribe=false&user_name=&build_version=2026070917"
        }
        // Cookie：优先 cURL 里的 Cookie 头，没有就用链接参数拼
        var cookie = headerValue("Cookie", in: text)
        if cookie == nil, let comps = URLComponents(string: urlString) {
            let items = Dictionary(
                (comps.queryItems ?? []).compactMap { item in
                    item.value.map { (item.name, $0) }
                }, uniquingKeysWith: { first, _ in first })
            let parts = ["exportkey", "key", "pass_ticket", "uin"].compactMap { name in
                items[name].map { "\(name)=\($0)" }
            }
            if !parts.isEmpty { cookie = parts.joined(separator: "; ") }
        }
        return CKCredential(url: urlString, cookie: cookie,
                            session: headerValue("x-wxgame-session", in: text))
    }

    // QQ 游戏 cURL（get-recent-play-game）：只取 Cookie，同步时走 QQGameFetcher
    static func parseQQ(_ text: String) throws -> CKCredential {
        guard let cookie = headerValue("Cookie", in: text),
              cookie.contains("skey=") else { throw CKError.badText }
        return CKCredential(
            url: "https://w.gamecenter.qq.com/v1/cgi-bin/mygame/get-recent-play-game",
            cookie: cookie, session: nil)
    }

    private static func headerValue(_ name: String, in text: String) -> String? {
        let pattern = "(?i)\(name):\\s*([^'\"\\r\\n]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.numberOfRanges > 1,
              let range = Range(m.range(at: 1), in: text) else { return nil }
        let value = String(text[range]).trimmingCharacters(in: .whitespaces)
        return value.isEmpty ? nil : value
    }

    // 游戏名模糊匹配：去空格标点、去括号后缀后相等，或一方包含另一方
    static func namesMatch(_ local: String, _ remote: String) -> Bool {
        nameMatchScore(local, remote) > 0
    }

    static func normalizedName(_ name: String) -> String { normalize(name) }

    // 匹配度：完全一致最高，包含关系按较短名字长度计，0 表示不匹配
    static func nameMatchScore(_ local: String, _ remote: String) -> Int {
        let a = normalize(local), b = normalize(remote)
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        if a == b { return 1000 + a.count }
        guard min(a.count, b.count) >= 2, a.contains(b) || b.contains(a) else { return 0 }
        return min(a.count, b.count)
    }

    // 规范化结果缓存：isQQSpeed/returnThreshold 每行每帧都调，
    // 游戏名就那么些，算过一次存起来，不再反复 lowercased+过滤分配
    private static var normalizedCache: [String: String] = [:]
    private static let normalizedCacheLock = NSLock()

    private static func normalize(_ name: String) -> String {
        normalizedCacheLock.lock()
        let hit = normalizedCache[name]
        normalizedCacheLock.unlock()
        if let hit { return hit }
        let result = normalizeUncached(name)
        normalizedCacheLock.lock()
        if normalizedCache.count > 512 { normalizedCache.removeAll() }
        normalizedCache[name] = result
        normalizedCacheLock.unlock()
        return result
    }

    private static func normalizeUncached(_ name: String) -> String {
        var s = name.lowercased()
        // 去掉括号后缀，如「王者荣耀（微信版）」
        if let idx = s.firstIndex(where: { $0 == "(" || $0 == "（" }) {
            s = String(s[..<idx])
        }
        let drop = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters).union(.symbols)
        return String(s.unicodeScalars.filter { !drop.contains($0) })
    }

    // 解析接口 JSON：找 my_game_list，逐项取名字/图标/最近在玩时间
    static func parseGames(_ data: Data) throws -> [CKGame] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CKError.expired("返回不是 JSON")
        }
        let errcode = (root["errcode"] as? NSNumber)?.intValue ?? 0
        guard errcode == 0 else {
            throw CKError.expired("errcode \(errcode) \(root["errmsg"] as? String ?? "")")
        }
        let list = findGameList(root) ?? []
        return list.compactMap { item -> CKGame? in
            guard let name = gameName(item) else { return nil }
            return CKGame(name: name, iconURL: iconURL(item),
                          lastPlayed: lastPlayedDate(item),
                          scoreDesc: name.contains("地下城") ? scoreDesc(item) : nil)
        }
    }

    private static func findGameList(_ value: Any) -> [[String: Any]]? {
        if let dict = value as? [String: Any] {
            if let list = dict["my_game_list"] as? [[String: Any]] { return list }
            for v in dict.values {
                if let found = findGameList(v) { return found }
            }
        }
        return nil
    }

    private static func gameName(_ item: [String: Any]) -> String? {
        if let app = item["appitem"] as? [String: Any] {
            for key in ["Name", "BriefName", "name"] {
                if let n = app[key] as? String, !n.isEmpty { return n }
            }
        }
        for key in ["Name", "name", "game_name", "app_name"] {
            if let n = item[key] as? String, !n.isEmpty { return n }
        }
        return nil
    }

    private static func scoreDesc(_ item: [String: Any]) -> String? {
        if let score = item["game_score"] as? [String: Any],
           let desc = score["score_desc"] as? String, !desc.isEmpty { return desc }
        if let app = item["appitem"] as? [String: Any],
           let score = app["game_score"] as? [String: Any],
           let desc = score["score_desc"] as? String, !desc.isEmpty { return desc }
        return nil
    }

    private static func iconURL(_ item: [String: Any]) -> String? {
        if let app = item["appitem"] as? [String: Any] {
            for key in ["IconURL", "icon_url", "Icon"] {
                if let u = app[key] as? String, u.hasPrefix("http") { return u }
            }
        }
        return nil
    }

    // 最近在玩时间字段名不确定：递归收集候选，按字段名打分取最可信的。
    // 候选分两类：相对文字（「2天前在玩」）带它对应的年龄区间，
    // 时间戳/日期文字不带区间。有相对文字时以腾讯文字为准：
    // 优先选年龄落在区间内（分钟/小时/天档位与文字一致）的时间戳，
    // 按原分数取最可信的；没有一致的就用相对文字换算的日期，
    // 保证显示天数跟腾讯文字一致（如文字2天前、时间戳却只满1天时，
    // 不再显示1天）。没有相对文字行为不变。
    private typealias Candidate = (score: Int, date: Date, ageRange: Range<Double>?)

    private static func lastPlayedDate(_ item: [String: Any]) -> Date? {
        var candidates: [Candidate] = []
        collect(item, key: "", into: &candidates)
        // 同分取最早的时间：登录时间通常比最后在玩晚，取最新会被它盖过
        let best: ([Candidate]) -> Candidate? = { list in
            list.max { $0.score != $1.score ? $0.score < $1.score : $0.date > $1.date }
        }
        let relatives = candidates.filter { $0.ageRange != nil }
        guard !relatives.isEmpty else { return best(candidates)?.date }
        let now = Date()
        let matching = candidates.filter { candidate in
            guard candidate.ageRange == nil else { return false }
            let age = now.timeIntervalSince(candidate.date)
            return relatives.contains { $0.ageRange!.contains(age) }
        }
        if let picked = best(matching) { return picked.date }
        // 相对文字同分取最新（最近的那个），不跟时间戳的取最早混
        return relatives.max { $0.date < $1.date }?.date
    }

    private static func collect(_ value: Any, key: String,
                                into candidates: inout [Candidate]) {
        let lower = key.lowercased()
        if let dict = value as? [String: Any] {
            for (k, v) in dict { collect(v, key: k, into: &candidates) }
            return
        }
        if let array = value as? [Any] {
            for v in array { collect(v, key: key, into: &candidates) }
            return
        }
        let keyScore = score(forKey: lower)
        if let number = value as? NSNumber, keyScore > 0,
           let date = date(fromTimestamp: number.doubleValue) {
            candidates.append((keyScore, date, nil))
        }
        if let text = value as? String {
            if let relative = relativeInfo(fromText: text) {
                candidates.append((1, relative.date, relative.ageRange))
            } else if keyScore > 0, let ts = Double(text),
                      let date = date(fromTimestamp: ts) {
                candidates.append((keyScore, date, nil))
            } else if keyScore > 0, let date = date(fromDateText: text) {
                candidates.append((keyScore, date, nil))
            }
        }
    }

    private static func score(forKey key: String) -> Int {
        let hasPlay = key.contains("play")
        let hasLast = key.contains("last") || key.contains("recent")
        if hasPlay && hasLast { return 10 }
        if hasPlay { return 8 }
        // 只有 login 没有 play 的是登录时间，不是最后在玩，大幅降分：
        // 有 play 候选时永远选不到它，没有 play 时才当兜底
        if key.contains("login") { return hasLast ? 2 : 1 }
        if hasLast && (key.contains("time") || key.contains("date")) { return 6 }
        if key.contains("time") || key.contains("date") || key.contains("timestamp") { return 3 }
        return 0
    }

    private static func date(fromTimestamp ts: Double) -> Date? {
        var seconds = ts
        if seconds > 10_000_000_000 { seconds /= 1000 } // 毫秒
        // 只认 2020 年之后、明天之前的时间戳，挡掉无关数字
        guard seconds > 1_577_836_800, seconds < Date().timeIntervalSince1970 + 86400
        else { return nil }
        return Date(timeIntervalSince1970: seconds)
    }

    // 相对文字换算：日期取区间起点（「2天前」=正好2天前，显示2天），
    // 年龄区间 [n个单位, n+1个单位) 用来挑档位一致的时间戳
    private static func relativeInfo(fromText text: String)
        -> (date: Date, ageRange: Range<Double>)? {
        let now = Date()
        if text.contains("刚刚") { return (now, 0..<60) }
        if text.contains("昨天") {
            return (now.addingTimeInterval(-86400), 86400..<172800)
        }
        let pattern = #"(\d+)\s*(分钟|小时|天|周|个月|月|年)前"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let nRange = Range(m.range(at: 1), in: text),
              let uRange = Range(m.range(at: 2), in: text),
              let n = Double(text[nRange]) else { return nil }
        let unitSeconds: Double
        switch String(text[uRange]) {
        case "分钟": unitSeconds = 60
        case "小时": unitSeconds = 3600
        case "天": unitSeconds = 86400
        case "周": unitSeconds = 604800
        case "个月", "月": unitSeconds = 2592000
        default: unitSeconds = 31536000
        }
        let start = n * unitSeconds
        return (now.addingTimeInterval(-start), start..<(start + unitSeconds))
    }

    private static func date(fromDateText text: String) -> Date? {
        for format in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = format
            if let d = f.date(from: text) { return d }
        }
        return nil
    }
}

enum CKFetcher {
    // dnfExactError：有地下城但准确抗魔值没拿到的原因，同步弹窗附带显示定位
    static func fetch(_ credential: CKCredential) async throws
        -> (games: [CKGame], dnfExactError: String?) {
        guard let url = URL(string: credential.url) else { throw CKError.badText }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
            + "MicroMessenger/8.0.75 NetType/WIFI Language/zh_CN",
                         forHTTPHeaderField: "User-Agent")
        request.setValue("https://game.weixin.qq.com/cgi-bin/h5/static/profile_v1/profile_game.html?wx_header=1",
                         forHTTPHeaderField: "Referer")
        if let cookie = credential.cookie {
            request.setValue(cookie, forHTTPHeaderField: "Cookie")
        }
        if let session = credential.session {
            request.setValue(session, forHTTPHeaderField: "x-wxgame-session")
        }
        let data: Data
        do {
            let (d, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw CKError.expired("接口过期，重新抓一次")
            }
            data = d
        } catch let error as CKError {
            throw error
        } catch {
            throw CKError.network(error.localizedDescription)
        }
        var games = try CKParser.parseGames(data)
        // 地下城准确抗魔值：游戏人生数据中心接口，复用同一份登录参数；
        // 存的参数缺 openid 等字段时，从游戏列表响应里递归找出来补
        var dnfExactError: String?
        if let idx = games.firstIndex(where: { $0.name.contains("地下城") }) {
            let extra = extractFields(from: data)
            let r = await fetchDNFExactScore(credential, extra: extra)
            if let exact = r.score {
                games[idx].scoreDesc = "抗魔值" + exact
            } else {
                dnfExactError = r.error ?? "未知原因"
            }
        }
        return (games, dnfExactError)
    }

    // 从游戏列表响应 JSON 里递归找准确数接口可能缺的字段值
    private static func extractFields(from data: Data) -> [String: String] {
        let wanted = ["openid", "uin", "build_version", "exportkey",
                      "pass_ticket", "key"]
        guard let root = try? JSONSerialization.jsonObject(with: data) else {
            return [:]
        }
        var found: [String: String] = [:]
        func walk(_ node: Any) {
            if found.count == wanted.count { return }
            if let dict = node as? [String: Any] {
                for name in wanted where found[name] == nil {
                    if let v = dict[name] {
                        if let str = v as? String, !str.isEmpty {
                            found[name] = str
                        } else if let num = v as? NSNumber {
                            found[name] = num.stringValue
                        }
                    }
                }
                for v in dict.values { walk(v) }
            } else if let arr = node as? [Any] {
                for v in arr { walk(v) }
            }
        }
        walk(root)
        return found
    }

    private static func fetchDNFExactScore(_ credential: CKCredential,
                                           extra: [String: String])
        async -> (score: String?, error: String?) {
        guard let src = URLComponents(string: credential.url) else {
            return (nil, "存的接口链接不对")
        }
        var items = (src.queryItems ?? []).filter {
            !["only_subscribe", "user_name", "appid", "scene", "abt", "wx_header"].contains($0.name)
        }
        // 存的参数缺哪个补哪个（空值算缺），已有不覆盖
        for (name, value) in extra where !value.isEmpty {
            if let i = items.firstIndex(where: { $0.name == name }) {
                if (items[i].value ?? "").isEmpty {
                    items[i] = URLQueryItem(name: name, value: value)
                }
            } else {
                items.append(URLQueryItem(name: name, value: value))
            }
        }
        items += [URLQueryItem(name: "appid", value: "wx15e4ed4511fd50c9"),
                  URLQueryItem(name: "scene", value: "2"),
                  URLQueryItem(name: "abt", value: "65"),
                  URLQueryItem(name: "wx_header", value: "1")]
        var comps = URLComponents()
        comps.scheme = "https"; comps.host = "game.weixin.qq.com"
        comps.path = "/cgi-bin/gamedatacenterwap/getgamedatahubindex"
        comps.queryItems = items
        guard let url = comps.url else { return (nil, "准确数链接拼不出来") }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
            + "MicroMessenger/8.0.75 NetType/WIFI Language/zh_CN",
                         forHTTPHeaderField: "User-Agent")
        let dict = Dictionary(items.compactMap { i in i.value.map { (i.name, $0) } },
                              uniquingKeysWith: { first, _ in first })
        if let key = dict["key"] { request.setValue(key, forHTTPHeaderField: "X-WECHAT-KEY") }
        if let uin = dict["uin"] { request.setValue(uin, forHTTPHeaderField: "X-WECHAT-UIN") }
        if let cookie = credential.cookie {
            request.setValue(cookie, forHTTPHeaderField: "Cookie")
        }
        let data: Data
        do {
            let (d, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                return (nil, "HTTP \(http.statusCode)：\(bodyPrefix(d))")
            }
            data = d
        } catch {
            return (nil, error.localizedDescription)
        }
        // 真机响应 data 里先是 head_info，抗魔值不在固定路径：
        // 递归找 name=抗魔值 的条目，不写死层级
        guard let root = try? JSONSerialization.jsonObject(with: data) else {
            return (nil, "响应不是预期数据：\(bodyPrefix(data))")
        }
        var found: String?
        func walk(_ value: Any) {
            guard found == nil else { return }
            if let dict = value as? [String: Any] {
                if (dict["name"] as? String) == "抗魔值" {
                    if let v = dict["value"] as? String, !v.isEmpty, v != "-" {
                        found = v; return
                    }
                    if let num = dict["value"] as? NSNumber {
                        found = num.stringValue; return
                    }
                }
                dict.values.forEach(walk)
            } else if let arr = value as? [Any] {
                arr.forEach(walk)
            }
        }
        walk(root)
        if let found { return (found, nil) }
        return (nil, "响应里没有抗魔值：\(bodyPrefix(data))")
    }

    private static func bodyPrefix(_ data: Data) -> String {
        var text = String(decoding: data.prefix(400), as: UTF8.self)
        // 诊断里打码 openid，别把账号标识露在弹窗截图里
        text = text.replacingOccurrences(
            of: "\"openid\":\"[^\"]+\"", with: "\"openid\":\"***\"",
            options: .regularExpression)
        return String(text.prefix(120))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}


// MARK: - QQ 游戏时间：QQ 游戏中心「最近玩的游戏」接口
// POST https://w.gamecenter.qq.com/v1/cgi-bin/mygame/get-recent-play-game
// 复用扫码存下的 QQ 登录 Cookie（与信用分同一份），不另存一份。
// 返回 gameList[].gameInfo{name,logoUrl,playTime}，playTime 为秒级时间戳，分页 pageNo。
enum QQGameFetcher {
    static func fetch(cookie: String) async throws -> [CKGame] {
        var cookies = parseCookies(cookie)
        guard cookies["skey"] != nil || cookies["p_skey"] != nil else {
            throw CKError.expired("QQ登录凭证不完整，重新扫码")
        }
        // 游戏中心凭证是扫码第二段用 superkey 当 clientkey 走
        // pt_get_pskey+jump 换的 gc_p_skey/gc_pt4_token（照 exe 原理）。
        // 有 gc_ 就用它顶 p_skey/pt4_token 同步，没有要重扫一次。
        let hasGameCenter = cookies["gc_p_skey"] != nil
        if let gc = cookies.removeValue(forKey: "gc_p_skey") {
            cookies["p_skey"] = gc
        }
        if let gcToken = cookies.removeValue(forKey: "gc_pt4_token") {
            cookies["pt4_token"] = gcToken
        }
        let exchangeDiag = hasGameCenter
            ? "已带游戏中心凭证"
            : "没游戏中心凭证，重新扫码一次" 
        let mergedCookie = cookies.map { "\($0.key)=\($0.value)" }
            .joined(separator: "; ")
        // g_tk 优先用换到的游戏中心 p_skey 算，再退 skey；p_tk 有无都试
        var attempts: [(gtk: Int, ptk: String?)] = []
        let ptk = cookies["pt4_token"]
        for key in ["p_skey", "skey"] {
            guard let v = cookies[key], !v.isEmpty else { continue }
            attempts.append((gTk(v), ptk))
            attempts.append((gTk(v), nil))
        }
        var seen = Set<String>()
        attempts = attempts.filter { seen.insert("\($0.gtk)|\($0.ptk ?? "")").inserted }
        var lastError: Error = CKError.expired("QQ同步失败")
        let deadline = Date().addingTimeInterval(5)
        for attempt in attempts {
            if Date() > deadline { break }
            do {
                return try await fetchPages(cookie: mergedCookie, gtk: attempt.gtk, ptk: attempt.ptk)
            } catch {
                if Task.isCancelled { throw error }
                lastError = error
            }
        }
        if case CKError.expired(let msg) = lastError {
            throw CKError.expired(msg + " [" + exchangeDiag + "]")
        }
        throw lastError
    }

    // URLSession 直发被游戏中心 403 拦（回 HTML）：改隐藏 WKWebView 打开
    // static.gamecenter.qq.com 页面（游戏中心 H5 实际域名，接口放行该来源；
    // 之前 speed 域名跨域被拦，fetch 直接 Load failed），在页面里 fetch 接口，带存的 Cookie
    private static func fetchPages(cookie: String, gtk: Int, ptk: String?) async throws -> [CKGame] {
        // 101 版真机：speed 来源 fetch 跨域 Load failed；static 来源能通但
        // 403。102 版先 URLSession 直发（Origin/Referer 照抓包 speed，
        // 带 gc 凭证），直发失败再退回 static 页面 fetch。
        do {
            return try await fetchPagesDirect(cookie: cookie, gtk: gtk, ptk: ptk)
        } catch {
            if Task.isCancelled { throw error }
            let runner = QQGameWebRunner(cookies: parseCookies(cookie), gtk: gtk, ptk: ptk)
            return try await runner.run()
        }
    }

    private static func fetchPagesDirect(cookie: String, gtk: Int,
                                         ptk: String?) async throws -> [CKGame] {
        var games: [CKGame] = []
        var total = Int.max
        var page = 1
        while games.count < total && page <= 10 {
            var url = "https://w.gamecenter.qq.com/v1/cgi-bin/mygame/get-recent-play-game"
                + "?t=\(Int(Date().timeIntervalSince1970 * 1000))&g_tk=\(gtk)"
            if let ptk, !ptk.isEmpty {
                url += "&p_tk=" + (ptk.addingPercentEncoding(
                    withAllowedCharacters: .alphanumerics) ?? ptk)
            }
            var req = URLRequest(url: URL(string: url)!)
            req.httpMethod = "POST"
            req.timeoutInterval = 5
            req.setValue("application/x-www-form-urlencoded",
                         forHTTPHeaderField: "Content-Type")
            req.setValue("https://speed.gamecenter.qq.com",
                         forHTTPHeaderField: "Origin")
            req.setValue("https://speed.gamecenter.qq.com/",
                         forHTTPHeaderField: "Referer")
            req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
                         + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 QQ/9.3.75",
                         forHTTPHeaderField: "User-Agent")
            req.setValue(cookie, forHTTPHeaderField: "Cookie")
            req.httpBody = ("params=" + (("{\"pageNo\":\(page)}")
                .addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""))
                .data(using: .utf8)
            let (data, resp) = try await URLSession.shared.data(for: req)
            let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else {
                throw CKError.expired("接口过期，重新抓一次")
            }
            let parsed = try parse(data)
            total = parsed.total
            if parsed.games.isEmpty { break }
            games += parsed.games
            page += 1
        }
        return games
    }

    @MainActor
    private final class QQGameWebRunner: NSObject, WKNavigationDelegate {
        private let cookies: [String: String]
        private let gtk: Int
        private let ptk: String?
        private var webView: WKWebView?
        private var continuation: CheckedContinuation<[CKGame], Error>?
        private var finished = false
        private var startedFetch = false
        private var wentStatic = false
        private var timeoutItem: DispatchWorkItem?

        nonisolated init(cookies: [String: String], gtk: Int, ptk: String?) {
            self.cookies = cookies
            self.gtk = gtk
            self.ptk = ptk
        }

        // 报错诊断：带实际页面域名（看有没有被重定向走）和 Cookie 名单，只列名字不带值
        private func diag(_ view: WKWebView? = nil) -> String {
            let host = view?.url?.host ?? webView?.url?.host ?? "static.gamecenter.qq.com"
            let names = cookies.filter { !$0.value.isEmpty }.keys
                .map { $0.hasPrefix("ptnick_") ? "ptnick_***" : $0 }
                .sorted().joined(separator: ",")
            return " [页面:\(host) Cookie:\(names)]"
        }

        func run() async throws -> [CKGame] {
            try await withCheckedThrowingContinuation { cont in
                continuation = cont
                let item = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    let stage = self.startedFetch ? "已发请求"
                        : (self.wentStatic ? "已跳static" : "还在youxi")
                    self.finish(.failure(CKError.expired(
                        "QQ同步超时[\(stage)]" + self.diag())))
                }
                timeoutItem = item
                DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: item)
                Task { await self.start() }
            }
        }

        private func start() async {
            let config = WKWebViewConfiguration()
            config.processPool = QQConsentWebView.sharedPool
            config.websiteDataStore = .nonPersistent()
            let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 640),
                                    configuration: config)
            webView.navigationDelegate = self
            webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
                + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 QQ/9.3.75"
            self.webView = webView
            let store = config.websiteDataStore.httpCookieStore
            for (name, value) in cookies where !value.isEmpty {
                if let c = HTTPCookie(properties: [
                    .name: name, .value: value, .domain: ".qq.com",
                    .path: "/", .secure: "TRUE"
                ]) {
                    await store.setCookie(c)
                }
            }
            if finished { return }
            // 103 版（用户选）：真打开游戏中心页面，让它自己走登录跳转、
            // 自己下发凭证，再在页面里 fetch。唤起 QQ 的 scheme 仍拦下。
            webView.load(URLRequest(url: URL(string: "https://youxi.gamecenter.qq.com/")!))
            // 104 版真机超时：didFinish 可能不来。强制推进：
            // 2.5 秒后不管页面加载完没都跳 static，再 1.5 秒后强制发请求
            // （2026-12-26 同步总时限改 5 秒，等待同步改短）。
            Task {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                guard !self.finished, !self.wentStatic else { return }
                self.wentStatic = true
                webView.load(URLRequest(url: URL(
                    string: "https://static.gamecenter.qq.com/")!))
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                guard !self.finished, !self.startedFetch else { return }
                // 不在 static 页不发请求（登录页发必跨域失败），
                // 重新跳 static，等 didCommit/didFinish 触发
                guard webView.url?.host == "static.gamecenter.qq.com" else {
                    webView.load(URLRequest(url: URL(
                        string: "https://static.gamecenter.qq.com/")!))
                    return
                }
                self.startedFetch = true
                await self.fetchAllPages(webView)
            }
        }

        // 页面可能想唤起 QQ App（mqqapi 等 scheme），一律拦下留在网页里
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let url = navigationAction.request.url
            let scheme = url?.scheme?.lowercased() ?? ""
            // 106 版真机：youxi 没认登录跳 ui.ptlogin2 登录页，
            // 在登录页 fetch 跨域 Load failed。拦下登录跳转，直接去 static
            if let host = url?.host, host.contains("ptlogin") || host.contains("qzone") {
                decisionHandler(.cancel)
                if !wentStatic {
                    wentStatic = true
                    webView.load(URLRequest(url: URL(
                        string: "https://static.gamecenter.qq.com/")!))
                }
                return
            }
            decisionHandler(scheme == "http" || scheme == "https" || scheme == "about"
                            ? .allow : .cancel)
        }

        // didCommit 时页面域名已定（static），不用等整页加载完就能 fetch
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            startFetchIfNeeded(webView)
        }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            if wentStatic { startFetchIfNeeded(webView) }
        }

        private func startFetchIfNeeded(_ webView: WKWebView) {
            guard !startedFetch, !finished,
                  let host = webView.url?.host,
                  host.hasSuffix("gamecenter.qq.com") else { return }
            if !wentStatic {
                // 103 版真机：youxi 页面 fetch 被跨域拦（Load failed）。
                // 实测接口只放行 static 来源（ACAO=static）。
                // 先在 youxi 真页面等它登录下发凭证，再跳 static 页 fetch，
                // 同一个 WebView 的 Cookie 保留。
                wentStatic = true
                Task {
                    try? await Task.sleep(nanoseconds: 800_000_000)
                    guard !self.finished else { return }
                    webView.load(URLRequest(url: URL(
                        string: "https://static.gamecenter.qq.com/")!))
                }
                return
            }
            startedFetch = true
            Task {
                try? await Task.sleep(nanoseconds: 200_000_000)
                await self.fetchAllPages(webView)
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!,
                     withError error: Error) {
            handleNavError(webView, error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            handleNavError(webView, error)
        }

        private func handleNavError(_ webView: WKWebView, _ error: Error) {
            // -999 请求被取消：页面跳 mqqapi/登录被 decidePolicy 拦下、
            // 或新导航顶掉旧导航都会报这个，不是真失败；
            // 之前直接 finish 报错，王姐同步就卡在这。忽略它，
            // 等 didCommit/didFinish 触发 fetch，实在没页面走超时
            if (error as NSError).code == NSURLErrorCancelled { return }
            guard !startedFetch else { return }
            finish(.failure(CKError.network(error.localizedDescription + diag(webView))))
        }

        private func fetchAllPages(_ webView: WKWebView) async {
            do {
                var games: [CKGame] = []
                var total = Int.max
                var page = 1
                while games.count < total && page <= 10 {
                    let text = try await fetchPage(webView, page: page)
                    let data = Data(text.utf8)
                    let parsed: (games: [CKGame], total: Int)
                    do {
                        parsed = try QQGameFetcher.parse(data)
                    } catch {
                        throw CKError.expired("\(error.localizedDescription): \(String(text.prefix(120)))" + diag(webView))
                    }
                    total = parsed.total
                    if parsed.games.isEmpty { break }
                    games += parsed.games
                    page += 1
                }
                finish(.success(games))
            } catch {
                finish(.failure(error))
            }
        }

        private func fetchPage(_ webView: WKWebView, page: Int) async throws -> String {
            let js = """
            try {
                const t = Date.now();
                let url = 'https://w.gamecenter.qq.com/v1/cgi-bin/mygame/get-recent-play-game'
                    + '?t=' + t + '&g_tk=' + gtk;
                if (ptk) { url += '&p_tk=' + encodeURIComponent(ptk); }
                const body = 'params=' + encodeURIComponent(JSON.stringify({ pageNo: page }));
                try {
                    const ctl = new AbortController();
                    setTimeout(function(){ ctl.abort(); }, 2500);
                    const r = await fetch(url, {
                        method: 'POST', credentials: 'include', signal: ctl.signal,
                        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                        body: body
                    });
                    return r.status + '\\n' + (await r.text());
                } catch (fetchError) {
                    return await new Promise(function(resolve) {
                        const xhr = new XMLHttpRequest();
                        xhr.open('POST', url, true);
                        xhr.withCredentials = true;
                        xhr.timeout = 2500;
                        xhr.setRequestHeader('Content-Type', 'application/x-www-form-urlencoded');
                        xhr.onload = function() { resolve(xhr.status + '\\n' + xhr.responseText); };
                        xhr.onerror = function() {
                            resolve('ERR\\nfetch: ' + fetchError.name + ' ' + fetchError.message
                                + ' | xhr status ' + xhr.status);
                        };
                        xhr.send(body);
                    });
                }
            } catch (e) {
                return 'ERR\\n' + e.name + ': ' + e.message;
            }
            """
            let result: Any?
            do {
                result = try await webView.callAsyncJavaScript(
                    js, arguments: ["page": page, "gtk": gtk, "ptk": ptk ?? ""],
                    in: nil, contentWorld: .page)
            } catch {
                throw CKError.expired("页面请求失败: \(String(error.localizedDescription.prefix(120)))" + diag(webView))
            }
            guard let raw = result as? String else {
                throw CKError.expired("页面没回数据" + diag(webView))
            }
            let parts = raw.split(separator: "\n", maxSplits: 1,
                                  omittingEmptySubsequences: false)
            let status = parts.first.flatMap { Int($0) } ?? 0
            let body = parts.count > 1 ? String(parts[1]) : ""
            if parts.first == "ERR" {
                throw CKError.expired("页面请求失败: \(String(body.prefix(160)))" + diag(webView))
            }
            guard status == 200 else {
                throw CKError.expired("HTTP \(status): \(String(body.prefix(120)))" + diag(webView))
            }
            return body
        }

        private func finish(_ result: Result<[CKGame], Error>) {
            guard !finished else { return }
            finished = true
            timeoutItem?.cancel()
            webView?.stopLoading()
            webView?.navigationDelegate = nil
            webView = nil
            continuation?.resume(with: result)
            continuation = nil
        }
    }

    static func fetchQB(cookie: String) async throws -> Int {
        var diag = ""
        let cookies = parseCookies(cookie)
        let uin = (cookies["uin"] ?? cookies["p_uin"] ?? "")
            .filter { $0.isNumber }
        guard !uin.isEmpty else { throw CKError.expired("没QQ号") }
        // 用户定：信用分和Q币用同一把扫码钥匙，游戏另外查。
        // 先试 qb 软件同款接口 my.pay.qq.com（带信用分 Cookie 直发），
        // 拿不到再退回 unipay 接口。
        if let url = URL(string: "https://my.pay.qq.com/cgi-bin/personal/"
                          + "balance_query_sortflow.cgi?items=qb,qd") {
            var req = URLRequest(url: url)
            req.timeoutInterval = 10
            req.setValue(cookie, forHTTPHeaderField: "Cookie")
            req.setValue("https://my.pay.qq.com/", forHTTPHeaderField: "Referer")
            if let (data, resp) = try? await URLSession.shared.data(for: req) {
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                if code == 200, let qb = parseQB(data) { return qb }
                diag += "my.pay=\(code)[\(String(decoding: data.prefix(80), as: UTF8.self))]; "
            } else { diag += "my.pay请求失败; " }
        }
        let openkey = cookies["p_skey"] ?? cookies["skey"] ?? ""
        var comps = URLComponents(string: "https://api.unipay.qq.com/v1/r/1450000186/wechat_query")!
        comps.queryItems = [
            URLQueryItem(name: "cmd", value: "4"),
            URLQueryItem(name: "pf", value: "mds_qq_qb-__mds_sq_qb_-html5"),
            URLQueryItem(name: "pfkey", value: "pfkey"),
            URLQueryItem(name: "from_h5", value: "1"),
            URLQueryItem(name: "from_https", value: "1"),
            URLQueryItem(name: "sandbox", value: ""),
            URLQueryItem(name: "openid", value: uin),
            URLQueryItem(name: "openkey", value: openkey),
            URLQueryItem(name: "session_id", value: "uin"),
            URLQueryItem(name: "session_type", value: "pskey_307"),
            URLQueryItem(name: "WxAppid", value: "wx951bdcac522929b6"),
            URLQueryItem(name: "qq_appid", value: ""),
            URLQueryItem(name: "offerId", value: "1450000186"),
        ]
        let url = comps.url!
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("https://pay.qq.com/", forHTTPHeaderField: "Referer")
        request.setValue("https://pay.qq.com", forHTTPHeaderField: "Origin")
        request.setValue(cookie, forHTTPHeaderField: "Cookie")
        if let (data, resp) = try? await URLSession.shared.data(for: request) {
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if let qb = parseQB(data) { return qb }
            diag += "unipay=\(code)[\(String(decoding: data.prefix(80), as: UTF8.self))]; "
        } else { diag += "unipay请求失败; " }
        // 直发拿不到（被拦/没数据）：改隐藏 WKWebView 打开 pay.qq.com，
        // 在页面里同源 fetch 同一接口，带存的 Cookie
        let runner = QQQBWebRunner(cookies: cookies, url: url.absoluteString)
        let text = try await runner.run()
        guard let qb = parseQB(Data(text.utf8)) else {
            throw CKError.expired(diag + "页面fetch[\(String(text.prefix(80)))]")
        }
        return qb
    }

    private static func parseQB(_ data: Data) -> Int? {
        // 响应可能是 JSON，也可能是 JSONP 包一层；qb_balance 可能是数字或字符串
        var text = String(decoding: data, as: UTF8.self)
        if let s = text.firstIndex(of: "{"), let e = text.lastIndex(of: "}") {
            text = String(text[s...e])
        }
        guard let root = try? JSONSerialization.jsonObject(
                with: Data(text.utf8)) as? [String: Any] else { return nil }
        func find(_ dict: [String: Any]) -> Int? {
            if let n = dict["qb_balance"] as? NSNumber { return Int((n.doubleValue * 100).rounded()) }
            if let s = dict["qb_balance"] as? String, let d = Double(s) { return Int((d * 100).rounded()) }
            for v in dict.values {
                if let d = v as? [String: Any], let r = find(d) { return r }
            }
            return nil
        }
        return find(root)
    }

    @MainActor
    private final class QQQBWebRunner: NSObject, WKNavigationDelegate {
        private let cookies: [String: String]
        private let url: String
        private var webView: WKWebView?
        private var continuation: CheckedContinuation<String, Error>?
        private var finished = false
        private var startedFetch = false
        private var timeoutItem: DispatchWorkItem?

        nonisolated init(cookies: [String: String], url: String) {
            self.cookies = cookies
            self.url = url
        }

        func run() async throws -> String {
            try await withCheckedThrowingContinuation { cont in
                continuation = cont
                let item = DispatchWorkItem { [weak self] in
                    self?.finish(.failure(CKError.expired("Q币查询超时")))
                }
                timeoutItem = item
                DispatchQueue.main.asyncAfter(deadline: .now() + 25, execute: item)
                Task { await self.start() }
            }
        }

        private func start() async {
            let config = WKWebViewConfiguration()
            config.processPool = QQConsentWebView.sharedPool
            config.websiteDataStore = .nonPersistent()
            let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 640),
                                    configuration: config)
            webView.navigationDelegate = self
            webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
                + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 QQ/9.3.75"
            self.webView = webView
            let store = config.websiteDataStore.httpCookieStore
            for (name, value) in cookies where !value.isEmpty {
                if let c = HTTPCookie(properties: [
                    .name: name, .value: value, .domain: ".qq.com",
                    .path: "/", .secure: "TRUE"
                ]) {
                    await store.setCookie(c)
                }
            }
            if finished { return }
            // 同 QQ 同步：空页 + baseURL 冒充 pay.qq.com 来源，
            // 不真打开页面免得跳登录/唤起 QQ 报 -999
            webView.loadHTMLString("<html><body></body></html>",
                                   baseURL: URL(string: "https://pay.qq.com/")!)
        }

        // 页面可能想唤起 QQ App（mqqapi 等 scheme），一律拦下留在网页里
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let scheme = navigationAction.request.url?.scheme?.lowercased() ?? ""
            decisionHandler(scheme == "http" || scheme == "https" ? .allow : .cancel)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard !startedFetch, !finished else { return }
            startedFetch = true
            Task { await self.fetchQB(webView) }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!,
                     withError error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            guard !startedFetch else { return }
            finish(.failure(CKError.network(error.localizedDescription)))
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            guard !startedFetch else { return }
            finish(.failure(CKError.network(error.localizedDescription)))
        }

        private func fetchQB(_ webView: WKWebView) async {
            let js = """
            try {
                try {
                    const r = await fetch(url, { credentials: 'include' });
                    return r.status + '\\n' + (await r.text());
                } catch (fetchError) {
                    return await new Promise(function(resolve) {
                        const xhr = new XMLHttpRequest();
                        xhr.open('GET', url, true);
                        xhr.withCredentials = true;
                        xhr.onload = function() { resolve(xhr.status + '\\n' + xhr.responseText); };
                        xhr.onerror = function() {
                            resolve('ERR\\nfetch: ' + fetchError.name + ' ' + fetchError.message
                                + ' | xhr status ' + xhr.status);
                        };
                        xhr.send();
                    });
                }
            } catch (e) {
                return 'ERR\\n' + e.name + ': ' + e.message;
            }
            """
            do {
                let result = try await webView.callAsyncJavaScript(
                    js, arguments: ["url": url], in: nil, contentWorld: .page)
                guard let raw = result as? String else {
                    throw CKError.expired("页面没回数据")
                }
                let parts = raw.split(separator: "\n", maxSplits: 1,
                                      omittingEmptySubsequences: false)
                let status = parts.first.flatMap { Int($0) } ?? 0
                let body = parts.count > 1 ? String(parts[1]) : ""
                if parts.first == "ERR" {
                    throw CKError.expired("Q币页面请求失败: \(String(body.prefix(160)))")
                }
                guard status == 200 else {
                    throw CKError.expired("HTTP \(status): \(String(body.prefix(120)))")
                }
                finish(.success(body))
            } catch {
                finish(.failure(error))
            }
        }

        private func finish(_ result: Result<String, Error>) {
            guard !finished else { return }
            finished = true
            timeoutItem?.cancel()
            webView?.stopLoading()
            webView?.navigationDelegate = nil
            webView = nil
            continuation?.resume(with: result)
            continuation = nil
        }
    }

    private static func parseCookies(_ cookie: String) -> [String: String] {
        var dict: [String: String] = [:]
        for part in cookie.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1)
            guard kv.count == 2 else { continue }
            dict[kv[0].trimmingCharacters(in: .whitespaces)] =
                kv[1].trimmingCharacters(in: .whitespaces)
        }
        return dict
    }

    // QQ 通用 g_tk：skey 的 5381 哈希
    private static func gTk(_ skey: String) -> Int {
        var hash = 5381
        for scalar in skey.unicodeScalars {
            hash = ((hash << 5) + hash + Int(scalar.value)) & 0x7fffffff
        }
        return hash
    }

    private static func parse(_ data: Data) throws -> (games: [CKGame], total: Int) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CKError.expired("返回不是 JSON")
        }
        if let code = (root["code"] as? NSNumber)?.intValue, code != 0 {
            throw CKError.expired("code \(code) \(root["msg"] as? String ?? root["message"] as? String ?? "")")
        }
        guard let found = findList(root) else {
            throw CKError.expired("没找到游戏列表")
        }
        let games = found.list.compactMap { item -> CKGame? in
            let info = item["gameInfo"] as? [String: Any] ?? item
            guard let name = info["name"] as? String, !name.isEmpty else { return nil }
            var icon = info["logoUrl"] as? String
            if let u = icon, u.hasPrefix("//") { icon = "https:" + u }
            var played: Date?
            if let ts = (info["playTime"] as? NSNumber)?.doubleValue, ts > 0 {
                played = Date(timeIntervalSince1970: ts > 1e11 ? ts / 1000 : ts)
            }
            return CKGame(name: name, iconURL: icon, lastPlayed: played)
        }
        return (games, found.total)
    }

    private static func findList(_ value: Any) -> (list: [[String: Any]], total: Int)? {
        if let dict = value as? [String: Any] {
            if let list = dict["gameList"] as? [[String: Any]] {
                return (list, (dict["totalNum"] as? NSNumber)?.intValue ?? list.count)
            }
            for v in dict.values {
                if let found = findList(v) { return found }
            }
        }
        return nil
    }
}


// MARK: - 腾讯游戏信用分
// 接口：GET https://credit.gamesafe.qq.com/cgi-bin/wx/query_common_credit
// 凭证是用户自己粘贴的链接/Cookie，只存本机钥匙串（与游戏 CK 分开的 service），
// 不写死、不上传。响应 JSON 分数字段名未知，递归健壮解析。

enum CreditError: LocalizedError {
    case noLink
    case badText
    case expired(String)
    case network(String)
    var errorDescription: String? {
        switch self {
        case .noLink: return "这个号还没存信用分链接，先粘贴一次"
        case .badText: return "没认出链接，把 query_common_credit 整条链接或 cURL 完整粘贴进来"
        case .expired(let m): return "信用分授权时间过期，请重新扫码授权"
        case .network(let m): return "查信用分失败，检查网络再试（\(m)）"
        }
    }
}

// 钥匙串存取：每个微信号一条，service 与游戏 CK 分开
enum CreditStore {
    private static let service = "com.kiko.gamelogin.credit"

    static func save(_ credential: CKCredential, accountID: UUID) throws {
        let data = try JSONEncoder().encode(credential)
        delete(accountID: accountID)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CreditError.network("钥匙串保存失败 \(status)")
        }
    }

    static func load(accountID: UUID) -> CKCredential? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(CKCredential.self, from: data)
    }

    static func delete(accountID: UUID) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum CreditParser {
    // 从粘贴文本提取：整条 query_common_credit 链接，或 cURL（含 Cookie 头）
    static func parse(_ text: String) throws -> CKCredential {
        let urlPattern = #"https://credit\.gamesafe\.qq\.com[^\s'"\\]+"#
        guard let regex = try? NSRegularExpression(pattern: urlPattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(m.range, in: text) else {
            throw CreditError.badText
        }
        let urlString = String(text[range])
        guard urlString.contains("query_common_credit") else {
            throw CreditError.badText
        }
        // Cookie：优先 cURL 里的 Cookie 头；没有就从文本/链接参数里
        // 拼 credit_access_token / credit_openid 等
        var cookie = headerValue("Cookie", in: text)
        if cookie == nil {
            var parts: [String] = []
            for name in ["credit_access_token", "credit_openid",
                         "access_token", "openid"] {
                if let value = cookieValue(name, in: text)
                    ?? queryValue(name, in: urlString) {
                    parts.append("\(name)=\(value)")
                }
            }
            if !parts.isEmpty { cookie = parts.joined(separator: "; ") }
        }
        return CKCredential(url: urlString, cookie: cookie, session: nil)
    }

    private static func headerValue(_ name: String, in text: String) -> String? {
        let pattern = "(?i)\(name):\\s*([^'\"\\r\\n]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.numberOfRanges > 1,
              let range = Range(m.range(at: 1), in: text) else { return nil }
        let value = String(text[range]).trimmingCharacters(in: .whitespaces)
        return value.isEmpty ? nil : value
    }

    private static func cookieValue(_ name: String, in text: String) -> String? {
        let pattern = "(?i)(?:^|[;\\s'\"])\(name)=([^;\\s'\"]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.numberOfRanges > 1,
              let range = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private static func queryValue(_ name: String, in urlString: String) -> String? {
        URLComponents(string: urlString)?.queryItems?
            .first { $0.name == name }?.value
    }

    // 解析响应 JSON 里的信用分：字段名未知，递归收集数字候选。
    // key 含 credit/score 的 0-1200 数字最可信；找不到再退到其他合理数字。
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
        // 兜底：0-1200 的合理数字里取最大的（分数通常是响应里最大的业务数字）
        if let value = fallback.max() {
            return value
        }
        throw CreditError.expired("没找到信用分")
    }

    private static func collect(_ value: Any, key: String,
                                named: inout [(score: Int, value: Int)],
                                fallback: inout [Int]) {
        if let dict = value as? [String: Any] {
            for (k, v) in dict { collect(v, key: k, named: &named, fallback: &fallback) }
            return
        }
        if let array = value as? [Any] {
            for v in array { collect(v, key: key, named: &named, fallback: &fallback) }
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

enum CreditFetcher {
    // 查分并带回服务器新发的 Cookie：服务器每次可能换新钥匙，
    // 不存回去就一直用旧钥匙，旧的到期就失效（2026-12-24 全号失效教训）
    static func fetchScore(_ credential: CKCredential) async throws
        -> (score: Int, cookie: String?) {
        guard let url = URL(string: credential.url) else { throw CreditError.badText }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
            + "MicroMessenger/8.0.75 NetType/WIFI Language/zh_CN",
                         forHTTPHeaderField: "User-Agent")
        request.setValue("https://credit.gamesafe.qq.com/",
                         forHTTPHeaderField: "Referer")
        if let cookie = credential.cookie {
            request.setValue(cookie, forHTTPHeaderField: "Cookie")
        }
        let data: Data
        var refreshedCookie: String?
        do {
            let (d, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode != 200 {
                    throw CreditError.expired("HTTP \(http.statusCode)")
                }
                // 收集这次响应新发的 Cookie，和旧的合并（同名用新的）
                let fields = http.allHeaderFields.reduce(into: [String: String]()) {
                    if let k = $1.key as? String, let v = $1.value as? String {
                        $0[k] = v
                    }
                }
                let fresh = HTTPCookie.cookies(
                    withResponseHeaderFields: fields, for: url)
                if !fresh.isEmpty {
                    var pairs: [(String, String)] = []
                    var seen = Set<String>()
                    for c in fresh where seen.insert(c.name).inserted {
                        pairs.append((c.name, c.value))
                    }
                    for part in (credential.cookie ?? "")
                        .split(separator: ";") {
                        let kv = part.split(separator: "=", maxSplits: 1)
                        guard kv.count == 2 else { continue }
                        let name = kv[0].trimmingCharacters(in: .whitespaces)
                        if seen.insert(name).inserted {
                            pairs.append((name, String(kv[1])
                                .trimmingCharacters(in: .whitespaces)))
                        }
                    }
                    refreshedCookie = pairs
                        .map { "\($0.0)=\($0.1)" }.joined(separator: "; ")
                }
            }
            data = d
        } catch let error as CreditError {
            throw error
        } catch {
            throw CreditError.network(error.localizedDescription)
        }
        return (try CreditParser.parseScore(data), refreshedCookie)
    }
}

// MARK: - QQ 扫码登录查信用分
// 流程与信用官网 QQ 登录一致：xlogin 拿登录签名 -> ptqrshow 出二维码 ->
// ptqrlogin 轮询扫码状态 -> check_sig 换 QQ 登录 CK（uin/skey/p_skey 等）->
// 带 CK 调 gamecredit 的 query_common_credit 查分。
// CK 只存本机钥匙串（独立 service），不写死、不上传。QQ CK 活得久，
// 以后一键查分直接带 CK 调查分接口，过期再重新扫码。

enum QQCreditStore {
    private static let service = "com.kiko.gamelogin.qqcredit"

    static func save(_ credential: CKCredential, accountID: UUID) throws {
        let data = try JSONEncoder().encode(credential)
        delete(accountID: accountID)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CreditError.network("钥匙串保存失败 \(status)")
        }
    }

    static func load(accountID: UUID) -> CKCredential? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(CKCredential.self, from: data)
    }

    static func delete(accountID: UUID) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountID.uuidString
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// 处罚详情文案（用户2026-12-27要具体的）：punish_list 逐条
// 「类型 游戏名 · 结束 yyyy-MM-dd」，结束=start_stmp+duration；
// start/duration 缺失或为0写「结束时间未知」，不猜永久。
// 已过期（结束时间已过）的不列，免得把结束的处罚当当前处罚。
// 非封号处罚（禁言/扣分等）也列。QQ/微信两条查询路径共用。
enum PunishDetail {
    static func lines(_ list: [[String: Any]]) -> [String] {
        let now = Date().timeIntervalSince1970
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return list.compactMap { item -> String? in
            let start = (item["start_stmp"] as? NSNumber)?.doubleValue ?? 0
            let duration = (item["duration"] as? NSNumber)?.doubleValue ?? 0
            if start > 0, duration > 0, start + duration < now { return nil }
            let type = (item["type"] as? String)
                .flatMap { $0.isEmpty ? nil : $0 } ?? "处罚"
            let game = (item["game_name"] as? String)
                .flatMap { $0.isEmpty ? nil : $0 } ?? "未知游戏"
            let end = (start > 0 && duration > 0)
                ? "结束 " + fmt.string(
                    from: Date(timeIntervalSince1970: start + duration))
                : "结束时间未知"
            return "\(type) \(game) · \(end)"
        }
    }

    // 弹窗整段：首行计数，下面逐条详情
    static func text(_ list: [[String: Any]], bannedCount: Int) -> String {
        let detail = lines(list)
        return (["处罚\(detail.count)条 封号\(bannedCount)个"] + detail)
            .joined(separator: "\n")
    }
}

enum QQCreditFetcher {
    // 处罚查询：返回当前生效封号的游戏名（wx.gamesafe.qq.com，抓包确认的接口）
    static func fetchPunishedGames(cookie: String) async -> ([String], String) {
        var comps = URLComponents(string: "https://wx.gamesafe.qq.com/cgi/proxy/penaltysvr/punish_query")!
        comps.queryItems = [
            URLQueryItem(name: "query_type", value: "3"),
            URLQueryItem(name: "limit", value: "10"),
            URLQueryItem(name: "user_id", value: QQCreditWebSession.parseCookie(cookie)["gs_id"] ?? QQCreditWebSession.parseCookie(cookie)["openid"] ?? ""),
            URLQueryItem(name: "appeal_type", value: "3")
        ]
        guard let url = comps.url else { return ([], "地址错") }
        var req = URLRequest(url: url)
        req.setValue(cookie, forHTTPHeaderField: "Cookie")
        req.setValue("https://wx.gamesafe.qq.com/static/proxy/query_punish/index.html",
                     forHTTPHeaderField: "Referer")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return ([], "请求失败") }
        let raw = String(data: data, encoding: .utf8) ?? ""
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["data"] as? [String: Any],
              let list = dataObj["punish_list"] as? [[String: Any]] else {
            return ([], String(raw.prefix(120)))
        }
        let now = Date().timeIntervalSince1970
        let names: [String] = list.compactMap { item -> String? in
            guard (item["type"] as? String) == "封号",
                  let name = item["game_name"] as? String, !name.isEmpty else { return nil }
            let start = (item["start_stmp"] as? NSNumber)?.doubleValue ?? 0
            let duration = (item["duration"] as? NSNumber)?.doubleValue ?? 0
            if start > 0, duration > 0, start + duration < now { return nil }
            return name
        }
        return (names, PunishDetail.text(list, bannedCount: names.count))
    }

    static let creditURL =
        "https://gamecredit.qq.com/api/qq/proxy/query_common_credit"
    static let userAgent =
        "Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 "
        + "(KHTML, like Gecko) Chrome/116.1.3702.40 Safari/537.36"

    // QQ gtk 算法：由 skey/p_skey 算，查分接口带上 g_tk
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

    // 查分：先带已存 CK 直查；auth failed（err=-6 等）说明 gamecredit
    // 会话（gs_code）没了或过期，拿 QQ 登录 CK（skey）走 graph 授权
    // 换新会话再查。返回分数和最新 CK，调用方存回钥匙串。
    static func fetchScore(cookie: String) async throws
        -> (score: Int, cookie: String) {
        // 93 版真机：redirect 已下发 p_skey@gamesafe.qq.com，
        // 导出优先 gamesafe 域；先照 exe 用 gamesafe 接口查分
        // （g_tk 由该 p_skey 算），不行再走 gamecredit 换会话。
        var gamesafeError = ""
        do {
            return (try await queryGamesafe(cookie: cookie), cookie)
        } catch { gamesafeError = error.localizedDescription }
        do {
            let score = try await query(cookie: cookie)
            return (score, cookie)
        } catch let error as CreditError {
            // 只有鉴权类失败才换会话重试，网络错误直接报
            guard case .expired = error else { throw error }
            let firstError = gamesafeError + "；" + error.localizedDescription
            let web = QQCreditWebSession(seedCookie: cookie)
            defer { web.cancel() }
            do {
                try await web.refreshGameCreditSession()
            } catch {
                throw CreditError.expired(
                    "\(firstError)；换新会话也失败："
                    + "\(error.localizedDescription)")
            }
            let fresh = web.cookieString()
            do {
                let score = try await query(cookie: fresh)
                return (score, fresh)
            } catch {
                throw CreditError.expired(
                    "\(error.localizedDescription)（已换新会话仍失败，"
                    + "Cookie：\(web.cookieNames())）")
            }
        }
    }

    // 查分诊断：Cookie 名清单 + g_tk 来源（只名字不含值）
    static func queryDiag(cookie: String) -> String {
        let pairs = QQCreditWebSession.parseCookie(cookie)
        let src = pairs["p_skey"] != nil ? "p_skey"
            : (pairs["skey"] != nil ? "skey" : "无")
        return "查分Cookie名=[" + pairs.keys.map { $0.hasPrefix("ptnick_") ? "ptnick_***" : $0 }.sorted().joined(separator: ",")
            + "] g_tk来源=" + src
    }

    // exe 查分：gamesafe proxy 优先，失败再 credit query_game_credit
    private static func queryGamesafe(cookie: String) async throws -> Int {
        let pairs = QQCreditWebSession.parseCookie(cookie)
        guard let gtk = gtk(cookie: cookie) else { throw CreditError.badText }
        // 只带 gamesafe/qq.com 域相关名，不带 superkey 等 ptlogin 名
        let keep = ["uin", "p_uin", "skey", "p_skey", "pt4_token",
                    "RK", "ptcz", "p_skey_forbid"]
        let header = keep.compactMap { n in
            pairs[n].map { "\(n)=\($0)" }
        }.joined(separator: "; ")
        var lastError: Error = CreditError.badText
        for base in ["https://gamesafe.qq.com/api/qq/proxy/query_common_credit?g_tk=",
                     "https://credit.gamesafe.qq.com/api/query_game_credit?query_type=1&appid=10000&g_tk="] {
            guard let url = URL(string: base + String(gtk)) else { continue }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("https://credit.gamesafe.qq.com/",
                             forHTTPHeaderField: "Referer")
            request.setValue(header, forHTTPHeaderField: "Cookie")
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                    throw CreditError.expired(
                        "gamesafe查分 HTTP \(http.statusCode)，"
                        + queryDiag(cookie: cookie))
                }
                if let root = try? JSONSerialization.jsonObject(with: data)
                    as? [String: Any] {
                    for key in ["err", "errcode", "code", "ret"] {
                        if let n = root[key] as? NSNumber, n.intValue != 0 {
                            throw CreditError.expired(
                                "gamesafe查分 \(key)=\(n.intValue)，"
                                + queryDiag(cookie: cookie))
                        }
                    }
                }
                return try CreditParser.parseScore(data)
            } catch { lastError = error }
        }
        throw lastError
    }

    private static func query(cookie: String) async throws -> Int {
        var urlString = creditURL
        if let gtk = gtk(cookie: cookie) {
            urlString += "?g_tk=\(gtk)"
        }
        guard let url = URL(string: urlString) else {
            throw CreditError.badText
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://gamecredit.qq.com/",
                         forHTTPHeaderField: "Referer")
        request.setValue(cookie, forHTTPHeaderField: "Cookie")
        let data: Data
        do {
            let (d, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw CreditError.expired("QQ查分 HTTP \(http.statusCode)")
            }
            data = d
        } catch let error as CreditError {
            throw error
        } catch {
            throw CreditError.network(error.localizedDescription)
        }
        if let root = try? JSONSerialization.jsonObject(with: data)
            as? [String: Any] {
            for key in ["err", "errcode", "code", "ret"] {
                if let n = root[key] as? NSNumber, n.intValue != 0 {
                    let msg = ["msg", "message", "errmsg"]
                        .compactMap { root[$0] as? String }
                        .first ?? ""
                    throw CreditError.expired(
                        "QQ查分返回 \(key)=\(n.intValue)"
                        + (msg.isEmpty ? "" : " \(String(msg.prefix(100)))")
                        + "，QQ登录可能过期了，重新扫码，"
                        + queryDiag(cookie: cookie))
                }
            }
        }
        do {
            return try CreditParser.parseScore(data)
        } catch {
            throw CreditError.expired(
                "QQ查分没返回分数（\(error.localizedDescription)），"
                + "QQ登录可能过期了，重新扫码")
        }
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

// 一次 QQ 扫码登录会话：ephemeral 会话 Cookie 只存内存，
// 手动跟随跳转收集每一跳的 Set-Cookie（不自动跟随，免得跳去别处卡住）
final class QQQRLoginSession: NSObject, URLSessionTaskDelegate {
    enum PollResult {
        case waiting
        case scanned
        case expired
        case success(cookie: String)
    }

    private let config: URLSessionConfiguration
    private var session: URLSession!
    private var loginSig = ""
    private var qrToken = 0

    override init() {
        config = URLSessionConfiguration.ephemeral
        config.httpCookieAcceptPolicy = .always
        config.timeoutIntervalForRequest = 20
        super.init()
        session = URLSession(configuration: config, delegate: self,
                             delegateQueue: nil)
    }

    func cancel() {
        session.invalidateAndCancel()
    }

    // 不自动跟随跳转，手动一跳一跳走并收集 Cookie
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    private func makeURL(_ base: String,
                         _ items: [(String, String)]) -> URL? {
        var comps = URLComponents(string: base)
        comps?.queryItems = items.map { URLQueryItem(name: $0.0, value: $0.1) }
        return comps?.url
    }

    private func get(_ url: URL, referer: String? = nil) async throws
        -> (Data, HTTPURLResponse?) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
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

    private func cookieValue(_ name: String) -> String? {
        config.httpCookieStorage?.cookies?
            .last { $0.name == name }?.value
    }

    // 第一步+第二步：拿登录签名，出二维码图片
    func start() async throws -> UIImage {
        guard let xlogin = makeURL(
            "https://xui.ptlogin2.qq.com/cgi-bin/xlogin",
            [("appid", "716027609"), ("daid", "383"), ("style", "33"),
             ("login_text", "登录"), ("hide_title_bar", "1"),
             ("hide_border", "1"), ("target", "self"),
             ("s_url", "https://graph.qq.com/oauth2.0/login_jump"),
             ("pt_3rd_aid", "102053620"), ("theme", "2")]) else {
            throw CreditError.badText
        }
        _ = try await get(xlogin)
        guard let sig = cookieValue("pt_login_sig"), !sig.isEmpty else {
            throw CreditError.expired("QQ登录第一步没拿到登录签名")
        }
        loginSig = sig
        guard let qrURL = makeURL(
            "https://xui.ptlogin2.qq.com/ssl/ptqrshow",
            [("appid", "716027609"), ("e", "2"), ("l", "M"), ("s", "3"),
             ("d", "72"), ("v", "4"),
             ("t", String(Date().timeIntervalSince1970)),
             ("daid", "383"), ("pt_3rd_aid", "102053620"),
             ("u1", "https://graph.qq.com/oauth2.0/login_jump")]) else {
            throw CreditError.badText
        }
        let (data, _) = try await get(
            qrURL, referer: "https://xui.ptlogin2.qq.com/")
        guard let qrsig = cookieValue("qrsig"), !qrsig.isEmpty else {
            throw CreditError.expired("QQ登录出二维码没拿到 qrsig")
        }
        // ptqrtoken = hash33(qrsig)，与网页端算法一致
        var hash = 0
        for scalar in qrsig.unicodeScalars {
            hash = (hash * 33 + Int(scalar.value)) & 2147483647
        }
        qrToken = hash
        guard let image = UIImage(data: data) else {
            throw CreditError.expired("QQ登录二维码图片没认出来")
        }
        return image
    }

    // 第三步：轮询扫码状态；成功后走 check_sig 换 CK
    func pollOnce() async throws -> PollResult {
        guard let url = makeURL(
            "https://xui.ptlogin2.qq.com/ssl/ptqrlogin",
            [("u1", "https://graph.qq.com/oauth2.0/login_jump"),
             ("ptqrtoken", String(qrToken)), ("ptredirect", "0"),
             ("h", "1"), ("t", "1"), ("g", "1"), ("from_ui", "1"),
             ("ptlang", "2052"),
             ("action", "0-0-\(Int(Date().timeIntervalSince1970 * 1000))"),
             ("js_ver", "24061312"), ("js_type", "1"),
             ("login_sig", loginSig), ("pt_uistyle", "40"),
             ("aid", "716027609"), ("daid", "383"),
             ("pt_3rd_aid", "102053620")]) else {
            throw CreditError.badText
        }
        let (data, _) = try await get(
            url, referer: "https://xui.ptlogin2.qq.com/")
        let text = String(data: data, encoding: .utf8) ?? ""
        // 返回形如 ptuiCB('66','0','','0','二维码未失效。','')
        let parts = text.components(separatedBy: "'")
        guard parts.count > 1 else {
            throw CreditError.expired(
                "QQ扫码状态没认出来：\(String(text.prefix(80)))")
        }
        switch parts[1] {
        case "66":
            return .waiting
        case "67":
            return .scanned
        case "65", "68":
            return .expired
        case "0":
            guard let checkURL = parts.first(where: {
                $0.hasPrefix("http") && $0.contains("check_sig")
            }).flatMap({ URL(string: $0) }) else {
                throw CreditError.expired("QQ扫码成功但没拿到 check_sig 链接")
            }
            let cookie = try await exchangeCK(checkURL: checkURL)
            return .success(cookie: cookie)
        default:
            throw CreditError.expired(
                "QQ扫码返回状态 \(parts[1])：\(String(text.prefix(80)))")
        }
    }

    // 第四步：GET check_sig，完整跟随跳转链收集 Cookie，
    // 再走 graph 授权换 gamecredit 会话（gs_code），一起作登录 CK。
    // 只拿 skey 查分会 err=-6 auth failed，必须带 gamecredit 会话。
    private func exchangeCK(checkURL: URL) async throws -> String {
        let web = QQCreditWebSession()
        defer { web.cancel() }
        // 先把扫码会话已有的 Cookie 带过去
        for cookie in config.httpCookieStorage?.cookies ?? [] {
            web.config.httpCookieStorage?.setCookie(cookie)
        }
        do {
            try await web.followChain(from: checkURL)
        } catch {
            if !web.cookieString().contains("skey=") {
                throw CreditError.expired(
                    "QQ扫码后换登录CK失败（\(error.localizedDescription)），"
                    + "Cookie：" + web.cookieNames())
            }
        }
        guard web.cookieString().contains("skey=") else {
            throw CreditError.expired(
                "QQ扫码后没拿到登录CK，Cookie：" + web.cookieNames())
        }
        // 换 gamecredit 会话；失败也先存 skey，查分时会自动再换，
        // 错误里带 Cookie 名单方便排查
        // 换会话失败也返回登录 CK，界面会打开授权页让用户点一次同意
        try? await web.refreshGameCreditSession()
        return web.cookieString()
    }
}

// 用游戏接口里的微信 CK（uin/key/exportkey/pass_ticket）走微信网页授权，
// 换腾讯游戏信用的新会话再查分。微信客户端打开授权页时就是把这几个参数
// 拼在授权链接后面；这里在 App 内带上同样参数请求，只查自己号的分数。
// 先试静默授权 snsapi_base，不行再试 snsapi_userinfo。
// 失败时报出卡在哪一步（不带任何 CK 值），方便真机截图排查。
enum CreditOAuthFetcher {
    static let creditURL =
        "https://credit.gamesafe.qq.com/cgi-bin/wx/query_common_credit"
    private static let appID = "wx78a9b4912fc42369"
    private static let redirectURI =
        "https://credit.gamesafe.qq.com/static/gamecredit_refactor/index.html"
    private static let userAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
        + "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
        + "MicroMessenger/8.0.75 NetType/WIFI Language/zh_CN"

    static func fetchScore(gameCK: CKCredential) async throws
        -> (score: Int, cookie: String?) {
        let params = ckParams(gameCK)
        let missing = ["uin", "key", "exportkey", "pass_ticket"]
            .filter { params[$0] == nil }
        guard missing.isEmpty else {
            throw CreditError.expired(
                "游戏接口里缺 \(missing.joined(separator: "/"))，"
                + "重新抓一次游戏接口再试")
        }
        var stages: [String] = []
        for scope in ["snsapi_base", "snsapi_userinfo"] {
            do {
                return try await attempt(scope: scope, params: params)
            } catch let error as CreditError {
                stages.append("\(scope)：\(error.localizedDescription)")
            } catch {
                stages.append("\(scope)：\(error.localizedDescription)")
            }
        }
        throw CreditError.expired(
            "用游戏接口授权没查到（" + stages.joined(separator: "；") + "）")
    }

    // 拼授权链接：微信客户端打开授权页时拼的就是这几个 CK 参数
    static func authURL(gameCK: CKCredential, scope: String) -> URL? {
        let params = ckParams(gameCK)
        guard ["uin", "key", "pass_ticket"]
            .allSatisfy({ params[$0] != nil }) else { return nil }
        var comps = URLComponents(
            string: "https://open.weixin.qq.com/connect/oauth2/authorize")!
        var items = [
            URLQueryItem(name: "appid", value: appID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "state", value: "123")
        ]
        for name in ["uin", "key", "version", "exportkey", "pass_ticket"] {
            if let value = params[name] {
                items.append(URLQueryItem(name: name, value: value))
            }
        }
        items.append(URLQueryItem(name: "wx_header", value: "0"))
        comps.queryItems = items
        comps.fragment = "wechat_redirect"
        return comps.url
    }

    static var webUserAgent: String { userAgent }

    private static func attempt(scope: String, params: [String: String])
        async throws -> (score: Int, cookie: String?) {
        var comps = URLComponents(
            string: "https://open.weixin.qq.com/connect/oauth2/authorize")!
        var items = [
            URLQueryItem(name: "appid", value: appID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "state", value: "123")
        ]
        for name in ["uin", "key", "version", "exportkey", "pass_ticket"] {
            if let value = params[name] {
                items.append(URLQueryItem(name: name, value: value))
            }
        }
        items.append(URLQueryItem(name: "wx_header", value: "0"))
        comps.queryItems = items
        comps.fragment = "wechat_redirect"
        guard let authURL = comps.url else { throw CreditError.badText }

        // ephemeral 会话的 Cookie 只存内存，不与 App 其他请求串号
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieAcceptPolicy = .always
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        // 1) 请求授权页，跟随跳转；成功会跳回信用站并带 code
        var authRequest = URLRequest(url: authURL)
        authRequest.timeoutInterval = 20
        authRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (authData, authResponse) = try await session.data(for: authRequest)
        let finalURL = authResponse.url
        let code = finalURL.flatMap {
            URLComponents(url: $0, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "code" }?.value
        }
        guard let code, !code.isEmpty else {
            let host = finalURL?.host ?? "未知"
            let hint = pageHint(authData)
            throw CreditError.expired(
                "授权没拿到 code，停在 \(host)\(hint.isEmpty ? "" : "（\(hint)）")")
        }

        // 2) 带 code 访问信用站，让服务器下发 credit 会话 Cookie
        if var back = URLComponents(string: redirectURI) {
            back.queryItems = [URLQueryItem(name: "code", value: code),
                               URLQueryItem(name: "state", value: "123")]
            if let backURL = back.url {
                var backRequest = URLRequest(url: backURL)
                backRequest.timeoutInterval = 20
                backRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
                _ = try? await session.data(for: backRequest)
            }
        }
        // 3) 查登录状态（有些版本在这里用 code 换会话）
        if var status = URLComponents(
            string: "https://credit.gamesafe.qq.com/cgi-bin/login_status") {
            status.queryItems = [URLQueryItem(name: "code", value: code)]
            if let statusURL = status.url {
                var statusRequest = URLRequest(url: statusURL)
                statusRequest.timeoutInterval = 20
                statusRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
                statusRequest.setValue("https://credit.gamesafe.qq.com/",
                                       forHTTPHeaderField: "Referer")
                _ = try? await session.data(for: statusRequest)
            }
        }

        // 4) 同一会话查信用分
        var creditRequest = URLRequest(url: URL(string: creditURL)!)
        creditRequest.timeoutInterval = 20
        creditRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        creditRequest.setValue("https://credit.gamesafe.qq.com/",
                               forHTTPHeaderField: "Referer")
        let (data, response) = try await session.data(for: creditRequest)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw CreditError.expired("拿到 code 但查分 HTTP \(http.statusCode)")
        }
        let score: Int
        do {
            score = try CreditParser.parseScore(data)
        } catch {
            let cookieNames = (config.httpCookieStorage?.cookies ?? [])
                .map(\.name).map { $0.hasPrefix("ptnick_") ? "ptnick_***" : $0 }.sorted().joined(separator: ",")
            throw CreditError.expired(
                "拿到 code 但查分没返回分数，会话 Cookie："
                + (cookieNames.isEmpty ? "无" : cookieNames))
        }
        let cookie = (config.httpCookieStorage?.cookies ?? [])
            .filter { $0.domain.contains("gamesafe.qq.com") }
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "; ")
        return (score, cookie.isEmpty ? nil : cookie)
    }

    // 从游戏接口链接参数和 Cookie 里收集 CK 参数（值只在本机用，不外发）
    private static func ckParams(_ credential: CKCredential) -> [String: String] {
        var params: [String: String] = [:]
        if let items = URLComponents(string: credential.url)?.queryItems {
            for item in items {
                if let value = item.value, !value.isEmpty {
                    params[item.name] = value
                }
            }
        }
        // 粘贴的是整段请求/cURL 时，从请求头里捞微信 CK（不用正则，直接找标记后取词）
        let text = credential.url
        func tokenAfter(_ marker: String, stop: String) -> String? {
            // 同名参数可能先以空值出现（如链接里 uin=&key=），跳过空的继续找
            var searchFrom = text.startIndex
            while let range = text.range(
                of: marker, options: .caseInsensitive,
                range: searchFrom..<text.endIndex) {
                var rest = text[range.upperBound...]
                while let first = rest.first,
                      first == " " || first == ":" || first == "=" {
                    rest = rest.dropFirst()
                }
                var value = ""
                for ch in rest {
                    if stop.contains(ch) || ch == "\n" || ch == "\r" { break }
                    value.append(ch)
                }
                if !value.isEmpty { return value }
                searchFrom = range.upperBound
            }
            return nil
        }
        if params["uin"] == nil {
            params["uin"] = tokenAfter("X-WECHAT-UIN", stop: " '\"")
        }
        if params["key"] == nil {
            params["key"] = tokenAfter("X-WECHAT-KEY", stop: " '\"")
        }
        if params["exportkey"] == nil {
            params["exportkey"] = tokenAfter("exportkey", stop: " '\"&")
        }
        if params["pass_ticket"] == nil {
            params["pass_ticket"] = tokenAfter("pass_ticket", stop: "& '\"")
        }
        if params["version"] == nil {
            // 先找 &version=，避免误取 clientversion
            params["version"] = tokenAfter("&version=", stop: "& '\"")
                ?? tokenAfter("version", stop: "& '\"")
        }
        // pass_ticket 等在抓包里常被多层编码（jsmonitor 里可达四层），
        // 解到稳定为止再拼授权链接，只解三层会剩一层 %2B/%3D 导致不认
        for name in ["uin", "exportkey", "pass_ticket"] {
            if var value = params[name] {
                for _ in 0..<6 {
                    guard let decoded = value.removingPercentEncoding,
                          decoded != value else { break }
                    value = decoded
                }
                params[name] = value
            }
        }
        if let cookie = credential.cookie {
            for pair in cookie.split(separator: ";") {
                let parts = pair.split(separator: "=", maxSplits: 1)
                if parts.count == 2 {
                    let name = parts[0].trimmingCharacters(in: .whitespaces)
                    let value = parts[1].trimmingCharacters(in: .whitespaces)
                    if params[name] == nil, !value.isEmpty {
                        params[name] = value
                    }
                }
            }
        }
        return params
    }

    // 授权页停住时，把页面可见文字摘一句出来说明原因（去掉标签和长串字符，不含 CK 值）
    private static func pageHint(_ data: Data) -> String {
        guard let html = String(data: data, encoding: .utf8) else { return "" }
        var text = html
        for pattern in ["(?is)<script.*?</script>", "(?is)<style.*?</style>",
                        "(?s)<[^>]+>", "[A-Za-z0-9+/=_-]{24,}"] {
            text = text.replacingOccurrences(
                of: pattern, with: " ", options: .regularExpression)
        }
        let cleaned = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return String(cleaned.prefix(80))
    }
}

// 信用分授权页：在 App 内打开带微信 CK 参数的授权链接，
// 用户点同意后跳回信用站，自动在页面里查分并把分数带回来。
struct CreditAuthWebView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var accountID: UUID
    var accountName: String
    var wxCKText: String? = nil
    var onScore: (Int) -> Void
    @State private var status = "正在打开授权页…"
    @State private var done = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Text(status)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                if let url = authPageURL {
                    CreditWebView(url: url) { score, cookie in
                        guard !done else { return }
                        done = true
                        do {
                            try store.applyWebCreditScore(
                                score, cookie: cookie, accountID: accountID)
                            Haptics.success()
                            onScore(score)
                            dismiss()
                        } catch {
                            status = error.localizedDescription
                            done = false
                        }
                    } onStatus: { text in
                        if !done { status = text }
                    }
                } else {
                    Spacer()
                    Text(missingHint)
                        .foregroundColor(.secondary)
                        .padding()
                    Spacer()
                }
            }
            .navigationTitle("「\(accountName)」信用分授权")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private var missingHint: String {
        let text = wxCKText ?? ""
        let marks = ["X-WECHAT-UIN", "X-WECHAT-KEY", "pass_ticket"]
            .map { "\($0)：\(text.contains($0) ? "有" : "无")" }
            .joined(separator: "，")
        return "没解析出完整 CK（\(marks)）。确认粘贴的是整段 cURL 再试"
    }

    private var authPageURL: URL? {
        if let wxCKText, !wxCKText.isEmpty {
            return CreditOAuthFetcher.authURL(
                gameCK: CKCredential(url: wxCKText),
                scope: "snsapi_userinfo")
        }
        guard let gameCK = store.gameCK(accountID: accountID) else {
            return nil
        }
        return CreditOAuthFetcher.authURL(
            gameCK: gameCK, scope: "snsapi_userinfo")
    }
}

struct CreditWebView: UIViewRepresentable {
    var url: URL
    var onScore: (Int, String?) -> Void
    var onStatus: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onScore: onScore, onStatus: onStatus)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.processPool = QQConsentWebView.sharedPool
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 640), configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = context.coordinator
        webView.customUserAgent = CreditOAuthFetcher.webUserAgent
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        webView.load(request)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var onScore: (Int, String?) -> Void
        var onStatus: (String) -> Void
        private var querying = false

        init(onScore: @escaping (Int, String?) -> Void,
             onStatus: @escaping (String) -> Void) {
            self.onScore = onScore
            self.onStatus = onStatus
        }

        func webView(_ webView: WKWebView,
                     didFinish navigation: WKNavigation!) {
            let host = webView.url?.host ?? ""
            if host.contains("open.weixin.qq.com") {
                onStatus("在授权页点同意，查到分数会自动回来")
                return
            }
            guard host.contains("credit.gamesafe.qq.com"), !querying else {
                onStatus("已打开 \(host.isEmpty ? "页面" : host)，等它加载完")
                return
            }
            querying = true
            onStatus("已跳回信用站，正在查分…")
            let js = """
            const r = await fetch('/cgi-bin/wx/query_common_credit', \
            {credentials: 'include'});
            return await r.text();
            """
            webView.callAsyncJavaScript(js, arguments: [:], in: nil,
                                        in: .page) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let value):
                    let text = (value as? String) ?? ""
                    if let score = try? CreditParser.parseScore(
                        Data(text.utf8)) {
                        webView.configuration.websiteDataStore
                            .httpCookieStore.getAllCookies { cookies in
                                let cookie = cookies
                                    .filter {
                                        $0.domain.contains("gamesafe.qq.com")
                                    }
                                    .map { "\($0.name)=\($0.value)" }
                                    .joined(separator: "; ")
                                self.onScore(
                                    score, cookie.isEmpty ? nil : cookie)
                            }
                    } else {
                        self.querying = false
                        self.onStatus("跳回来了但还没查到分数，"
                            + "等页面显示分数后关掉重开试试")
                    }
                case .failure:
                    self.querying = false
                    self.onStatus("查分请求失败，检查网络后关掉重开")
                }
            }
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            onStatus("页面加载失败：\(error.localizedDescription)")
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            onStatus("页面打开失败：\(error.localizedDescription)")
        }
    }
}

// QQ 扫码登录页：出二维码等扫码，成功存 CK 并查分；关页面取消轮询
// QQ 授权同意页：带扫码登录 Cookie 打开，用户点一次同意，
// 跳回 gamecredit 带 code 时拦截交给回调
struct QQConsentWebView: UIViewRepresentable {
    static let sharedPool = WKProcessPool()
    var cookie: String
    var mode: String = "QQ"
    var onCode: (String) -> Void
    var onStatus: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(onCode: onCode, onStatus: onStatus)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.processPool = QQConsentWebView.sharedPool
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 640), configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        let store = config.websiteDataStore.httpCookieStore
        let pairs = QQCreditWebSession.parseCookie(cookie)
        var pending = pairs.count * 6
        var loaded = false
        let loadOnce = {
            if !loaded {
                loaded = true
                let qqURL = "https://graph.qq.com/oauth2.0/show?which=Login&display=pc&response_type=code&client_id=102053620&redirect_uri=https%3A%2F%2Fgamecredit.qq.com%2Flogin-ui%2Findex.html%3FcPageName%3Dmiddle%26type%3DQQ%26backUrl%3Dhttps%3A%2F%2Fgamecredit.qq.com%2Fstatic%2Fweb%2Findex.html%26appId%3D102053620&state=qqconnect_1&scope=all&style=qr"
                let wxURL = "https://open.weixin.qq.com/connect/qrconnect?appid=wxfe1251bd1e58b19e&scope=snsapi_login&redirect_uri=https%3A%2F%2Fgamecredit.qq.com%2Flogin-ui%2Findex.html%3FcPageName%3Dmiddle%26type%3DWX%26backUrl%3Dhttps%3A%2F%2Fgamecredit.qq.com%2Fstatic%2Fweb%2Findex.html%26appId%3Dwxfe1251bd1e58b19e&state=wxlogin_1&login_type=jssdk&self_redirect=true&style=black"
                let target = mode == "WX" ? wxURL : qqURL
                let html = "<meta charset=utf-8><script>setTimeout(function(){location.href='\(target)'},120)</script>"
                webView.loadHTMLString(html, baseURL: nil)
            }
        }
        onStatus("正在打开官网…")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { loadOnce() }
        if pending == 0 {
            loadOnce()
            return webView
        }
        for (name, value) in pairs {
            for domain in [".qq.com", "graph.qq.com", "xui.ptlogin2.qq.com", "ptlogin2.qq.com", "connect.qq.com", "gamecredit.qq.com"] {
                if let c = HTTPCookie(properties: [
                    .name: name, .value: value, .domain: domain, .path: "/", .secure: "TRUE"
                ]) {
                    store.setCookie(c) {
                        pending -= 1
                        if pending == 0 { loadOnce() }
                    }
                } else {
                    pending -= 1
                }
            }
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var onCode: (String) -> Void
        var onStatus: (String) -> Void
        var done = false
        init(onCode: @escaping (String) -> Void,
             onStatus: @escaping (String) -> Void) {
            self.onCode = onCode
            self.onStatus = onStatus
        }
        func webView(_ webView: WKWebView,
                     didStartProvisionalNavigation navigation: WKNavigation!) {
            onStatus("正在打开 \(webView.url?.host ?? "?")…")
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let host = webView.url?.host ?? "?"
            let path = webView.url?.path ?? ""
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                let script = """
                (function(){
                  var els=[].slice.call(document.querySelectorAll('a,button,input,div,span'));
                  var hit=els.filter(function(e){var t=(e.innerText||e.value||'').trim();return t==='同意'||t==='授权'||t==='同意授权'||t==='登录';})[0];
                  if(hit){hit.click();return 'clicked';}
                  return document.body?document.body.innerText.length:-1;
                })()
                """
                webView.evaluateJavaScript(script) { result, _ in
                    let desc = (result as? String)
                        ?? String((result as? NSNumber)?.intValue ?? -2)
                    DispatchQueue.main.async {
                        self.onStatus("授权页停在 \(host)\(path)，内容 \(desc)")
                    }
                }
            }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!,
                     withError error: Error) {
            onStatus("授权页加载失败：\(error.localizedDescription)")
        }
        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            onStatus("授权页加载失败：\(error.localizedDescription)")
        }
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url,
               url.host == "gamecredit.qq.com",
               let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                   .queryItems?.first(where: { $0.name == "code" })?.value,
               !code.isEmpty {
                decisionHandler(.cancel)
                if !done {
                    done = true
                    onCode(code)
                }
                return
            }
            decisionHandler(.allow)
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}

// 按修复版说明原样 present 全屏，不嵌 SwiftUI 容器
func presentCreditLogin(platform: CreditLoginViewController.Platform,
                        accountID: UUID, store: AppStore,
                        onMessage: @escaping (String) -> Void) {
    let vc = CreditLoginViewController(platform: platform)
    vc.modalPresentationStyle = .fullScreen
    var pendingMessage: String?
    var pendingPunishDetail: String?
    vc.onLoginSuccess = { cookie, diagnostic in
        Task { @MainActor in
            do {
                try store.saveQQCredit(cookie: cookie, accountID: accountID)
                store.setCreditPlatform(platform == .qq ? "QQ" : "微信", accountID: accountID)
                let score = try await store.syncCredit(accountID: accountID)
                pendingMessage = "登录信息已授权，信用分 \(score)。"
            } catch {
                pendingMessage = "登录凭证已保存，但这次查分没成功。关掉后点信用分再试一次。"
            }
        }
    }
    vc.onPunishedGames = { names in
        Task { @MainActor in store.applyPunishedGames(names, accountID: accountID) }
    }
    vc.onPunishDetail = { detail in pendingPunishDetail = detail }
    vc.onClose = {
        let parts = [pendingMessage, pendingPunishDetail].compactMap { $0 }
        if !parts.isEmpty { onMessage(parts.joined(separator: "\n")) }
    }
    guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first,
          let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scene.windows.first?.rootViewController else { return }
    var top = root
    while let presented = top.presentedViewController { top = presented }
    top.present(vc, animated: true)
}

// 游戏中心单独扫码：549000912 直接落 youxi.gamecenter 拿 gc 凭证，
// 合并进已有 QQ 凭证（信用分那份不动），没旧凭证就单独存这份
func presentGameCenterLogin(accountID: UUID, store: AppStore,
                            onMessage: @escaping (String) -> Void) {
    let vc = CreditLoginViewController(platform: .qq, purpose: .gameCenter)
    vc.modalPresentationStyle = .fullScreen
    var pendingMessage: String?
    vc.onLoginSuccess = { cookie, diagnostic in
        Task { @MainActor in
            var merged = QQCreditWebSession.parseCookie(cookie)
            if let old = QQCreditStore.load(accountID: accountID)?.cookie {
                for (k, v) in QQCreditWebSession.parseCookie(old)
                where merged[k] == nil { merged[k] = v }
                // gc_ 以这次扫到的为准，其余旧值保留
                for (k, v) in QQCreditWebSession.parseCookie(cookie)
                where k.hasPrefix("gc_") { merged[k] = v }
            }
            let mergedString = merged.map { "\($0.key)=\($0.value)" }
                .sorted().joined(separator: "; ")
            do {
                try store.saveQQCredit(cookie: mergedString, accountID: accountID)
                store.setCreditPlatform("QQ", accountID: accountID)
                pendingMessage = merged["gc_p_skey"] != nil
                    ? "游戏中心凭证已保存，点同步游戏时间试。"
                    : "这次没拿到游戏中心凭证。"
            } catch {
                pendingMessage = "保存失败。"
            }
        }
    }
    vc.onClose = { if let pendingMessage { onMessage(pendingMessage) } }
    guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first,
          let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scene.windows.first?.rootViewController else { return }
    var top = root
    while let presented = top.presentedViewController { top = presented }
    top.present(vc, animated: true)
}

// 把修复版 CreditLoginViewController 原样嵌进 SwiftUI 全屏页
struct CreditLoginRepresentable: UIViewControllerRepresentable {
    var platform: CreditLoginViewController.Platform
    func makeUIViewController(context: Context) -> CreditLoginViewController {
        CreditLoginViewController(platform: platform)
    }
    func updateUIViewController(_ uiViewController: CreditLoginViewController, context: Context) {}
}

struct QQCreditLoginView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var accountID: UUID
    var accountName: String
    @State private var qrImage: UIImage?
    @State private var status = "正在生成二维码…"
    @State private var expired = false
    @State private var loginTask: Task<Void, Never>?
    @State private var consentCookie: String?
    @State private var showConsent = false
    @State private var loginMode = "QQ"

    var body: some View {
        NavigationView {
            VStack(spacing: Tokens.spaceL) {
                if !showConsent {
                    Text("用QQ扫一扫给「\(accountName)」登录查信用分")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
                if showConsent {
                    EmptyView()
                } else if let qrImage {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 240, height: 240)
                        .padding(Tokens.spaceM)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(
                            cornerRadius: Tokens.radius, style: .continuous))
                } else {
                    ProgressView()
                        .frame(width: 240, height: 240)
                }
                Text(status)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                if !showConsent {
                    Text("另一台手机扫，或截图后用QQ从相册识别。登录状态只存这台手机，以后一键查分不用再扫。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                if showConsent, let consentCookie {
                    Button(loginMode == "QQ" ? "微信扫码登录" : "QQ扫码登录") { loginMode = loginMode == "QQ" ? "WX" : "QQ"; showConsent = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { showConsent = true } }
                        .font(.headline)
                    CreditLoginRepresentable(platform: loginMode == "WX" ? .wx : .qq)
                        .id(loginMode)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(
                        cornerRadius: Tokens.radius, style: .continuous))
                } else if expired {
                    Button("刷新二维码") { start() }
                        .font(.headline)
                }
                Spacer()
            }
            .padding(Tokens.spaceL)
            .navigationTitle("QQ扫码登录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear { start() }
        .onDisappear { loginTask?.cancel() }
    }

    private func finishConsent(cookie: String, code: String) {
        status = "授权成功，查信用分中…"
        Task { @MainActor in
            do {
                let web = QQCreditWebSession(seedCookie: cookie)
                defer { web.cancel() }
                let full = try await web.exchangeCode(code)
                try store.saveQQCredit(cookie: full, accountID: accountID)
                let score = try await store.syncCredit(accountID: accountID)
                Haptics.success()
                status = "信用分 \(score)"
                    + (score < 100 ? "，低于100，已标记信用分不足" : "")
                consentCookie = nil
                try? await Task.sleep(nanoseconds: 800_000_000)
                dismiss()
            } catch {
                status = error.localizedDescription
                expired = true
            }
        }
    }

    private func start() {
        loginTask?.cancel()
        // 官网同款：直接打开授权页扫码，不移植凭证
        consentCookie = ""
        showConsent = true
        status = "用QQ扫授权页里的二维码"
        return
        consentCookie = nil
        expired = false
        qrImage = nil
        status = "正在生成二维码…"
        loginTask = Task { @MainActor in
            let session = QQQRLoginSession()
            defer { session.cancel() }
            do {
                let image = try await session.start()
                guard !Task.isCancelled else { return }
                qrImage = image
                status = "等待扫码…"
                while !Task.isCancelled {
                    try await Task.sleep(nanoseconds: 2_000_000_000)
                    guard !Task.isCancelled else { return }
                    switch try await session.pollOnce() {
                    case .waiting:
                        status = "等待扫码…"
                    case .scanned:
                        status = "已扫码，请在QQ里确认登录"
                    case .expired:
                        status = "二维码过期了，点刷新重新出码"
                        expired = true
                        return
                    case .success(let cookie):
                        status = "登录成功，查信用分中…"
                        try store.saveQQCredit(cookie: cookie,
                                               accountID: accountID)
                        if !cookie.contains("gs_code=") {
                            status = "还差点一次同意授权"
                            consentCookie = cookie
                            return
                        }
                        let score = try await store.syncCredit(
                            accountID: accountID)
                        Haptics.success()
                        status = "信用分 \(score)"
                            + (score < 100 ? "，低于100，已标记信用分不足" : "")
                        try? await Task.sleep(nanoseconds: 800_000_000)
                        dismiss()
                        return
                    }
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                status = error.localizedDescription
                expired = true
            }
        }
    }
}

// CK 同步勾选页：接口全部游戏列出来，已添加默认勾选（确认后更新时间），
// 未添加可勾选加入；取消不改任何数据
struct CKSyncPickerView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    var selection: CKSyncSelection
    var onApplied: (Int, Int, Int) -> Void
    @State private var selectedIDs: Set<UUID> = []
    @State private var search = ""
    @State private var applied = false

    private var filtered: [CKSyncCandidate] {
        search.isEmpty ? selection.candidates
            : selection.candidates.filter {
                $0.game.name.localizedCaseInsensitiveContains(search)
            }
    }
    private var selected: [CKSyncCandidate] {
        selection.candidates.filter { selectedIDs.contains($0.id) }
    }
    private var updateCount: Int { selected.filter(\.isExisting).count }
    private var addCount: Int { selected.count - updateCount }
    private var allFilteredSelected: Bool {
        !filtered.isEmpty && filtered.allSatisfy { selectedIDs.contains($0.id) }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                List {
                    Section {
                        ForEach(filtered) { candidate in
                            Button {
                                Haptics.tap()
                                if selectedIDs.contains(candidate.id) {
                                    selectedIDs.remove(candidate.id)
                                } else {
                                    selectedIDs.insert(candidate.id)
                                }
                            } label: {
                                HStack(spacing: Tokens.spaceM) {
                                    Image(systemName: selectedIDs.contains(candidate.id)
                                          ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundColor(selectedIDs.contains(candidate.id)
                                                         ? Tokens.primary(dark: colorScheme == .dark)
                                                         : .secondary)
                                    GameIconView(name: candidate.game.name,
                                                 iconURL: candidate.game.iconURL, size: 44)
                                    VStack(alignment: .leading, spacing: Tokens.spaceXS) {
                                        Text(candidate.game.name).font(.headline)
                                            .foregroundColor(.primary).lineLimit(1)
                                        Text(subtitle(candidate))
                                            .font(.subheadline)
                                            .foregroundColor(candidate.isExisting
                                                             ? .secondary
                                                             : Tokens.primary(dark: colorScheme == .dark))
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, Tokens.spaceXS)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(candidate.game.name)，\(candidate.isExisting ? "已添加" : "未添加")，\(selectedIDs.contains(candidate.id) ? "已勾选" : "未勾选")")
                        }
                        if filtered.isEmpty {
                            Text("没有搜到这个游戏")
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                    } header: {
                        HStack {
                            Text("全部游戏 \(selection.candidates.count) 个 · 已选 \(selectedIDs.count)")
                                .textCase(nil)
                            Spacer()
                            if !filtered.isEmpty {
                                Button(allFilteredSelected ? "取消全选" : "全选") {
                                    Haptics.tap()
                                    if allFilteredSelected {
                                        selectedIDs.subtract(filtered.map(\.id))
                                    } else {
                                        selectedIDs.formUnion(filtered.map(\.id))
                                    }
                                }
                                .font(.subheadline.bold())
                                .textCase(nil)
                            }
                        }
                    } footer: {
                        Text("已添加的默认勾选，确认后更新最后在玩时间；没添加的勾上会加入「\(selection.accountName)」。"
                             + (selection.unregisteredGameIDs.isEmpty
                                ? ""
                                : "App 已添加但接口查不到的 \(selection.unregisteredGameIDs.count) 个会标没注册，记录保留。")
                             + "取消不会改动。")
                    }
                }
                .cardList()
                .searchable(text: $search, prompt: "搜索游戏名")

                VStack(spacing: Tokens.spaceS) {
                    Text(selectedIDs.isEmpty && selection.unregisteredGameIDs.isEmpty
                         ? "勾上要同步的游戏"
                         : "将更新 \(updateCount) 个已添加 · 添加 \(addCount) 个新游戏"
                            + (selection.unregisteredGameIDs.isEmpty
                               ? ""
                               : " · \(selection.unregisteredGameIDs.count) 个没注册"))
                        .font(.subheadline.bold())
                        .foregroundColor(selectedIDs.isEmpty
                                         && selection.unregisteredGameIDs.isEmpty
                                         ? .secondary : .primary)
                    Button {
                        guard !applied else { return }
                        applied = true
                        Haptics.success()
                        let result = store.applyCKSelection(
                            accountID: selection.accountID, selected: selected,
                            unregisteredGameIDs: selection.unregisteredGameIDs)
                        onApplied(result.updated, result.added, result.unregistered)
                        dismiss()
                    } label: {
                        Text("确认同步")
                            .font(.headline)
                            .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Tokens.spaceM)
                            .primaryGlass(kind: .rounded(Tokens.buttonRadius),
                                          enabled: !selectedIDs.isEmpty
                                              || !selection.unregisteredGameIDs.isEmpty)
                            .contentShape(RoundedRectangle(cornerRadius: Tokens.buttonRadius, style: .continuous))
                    }
                    .buttonStyle(PressSpringButtonStyle())
                    .disabled(selectedIDs.isEmpty
                              && selection.unregisteredGameIDs.isEmpty)
                }
                .padding(.horizontal, Tokens.pageMargin)
                .padding(.vertical, Tokens.spaceM)
                .background(Tokens.cardBackground(dark: colorScheme == .dark))
            }
            .pageBackground()
            .navigationTitle("选择要同步的游戏")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                // 已添加默认勾选，未添加默认不勾
                selectedIDs = Set(selection.candidates.filter(\.isExisting).map(\.id))
            }
        }
        .navigationViewStyle(.stack)
    }

    private func subtitle(_ candidate: CKSyncCandidate) -> String {
        let played = candidate.game.lastPlayed.map {
            GameItem.elapsedText(since: $0)
        } ?? "时间未知"
        return candidate.isExisting ? "已添加 · \(played)" : "未添加 · \(played)"
    }
}

// 接口同步页：游戏查询接口、信用分接口两块分开显示，各自粘贴保存，互不冲掉
struct CKPasteView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss
    var accountID: UUID
    var accountName: String
    @State private var gameText = ""
    @State private var creditText = ""
    @State private var workingGame = false
    @State private var workingCredit = false
    @State private var gameMessage: String?
    @State private var creditMessage: String?
    @State private var showDeleteCKConfirm = false
    @State private var manualScore = ""
    @State private var showDeleteCreditConfirm = false
    @State private var showClearCreditConfirm = false
    @State private var showDeleteQQConfirm = false
    @State private var ckSelection: CKSyncSelection?
    // 没添加游戏且勾选添加开关关着时保存 CK：先弹提示，不闷头同步完加 0 个
    @State private var showCKPickOffAlert = false

    var body: some View {
        NavigationView {
            Form {
                // 游戏查询接口一块：状态 + 粘贴框 + 保存同步 + 删除
                Section {
                    HStack(spacing: 6) {
                        Image(systemName: store.hasCK(accountID: accountID)
                              ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(store.hasCK(accountID: accountID) ? .green : .secondary)
                        Text(store.hasCK(accountID: accountID) ? "已存游戏查询接口" : "没存游戏查询接口")
                            .foregroundColor(.secondary)
                    }
                    TextEditor(text: $gameText)
                        .frame(minHeight: 120)
                        .font(.footnote)
                        .autocorrectionDisabled()
                    Button(workingGame ? "同步中…" : "保存并同步游戏") { saveGameAndSync() }
                        .disabled(workingGame || gameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if let gameMessage {
                        Text(gameMessage).foregroundColor(.secondary)
                    }
                    if store.hasCK(accountID: accountID) {
                        Button("删除已存的游戏查询接口", role: .destructive) {
                            showDeleteCKConfirm = true
                        }
                    }
                } header: {
                    Text("把「\(accountName)」的整条游戏查询CURL 粘贴进来")
                        .textCase(nil)
                } footer: {
                    Text("粘游戏 cURL（getmygamelist）整条进来。"
                         + (store.ckPickNewGamesEnabled
                            ? "保存后列出这个号的全部游戏勾选，没添加的可勾选加入（「我的」里可关）。"
                            : "只更新这个号在 App 里已添加的，没添加的不会加进来。")
                         + "只存这台手机的钥匙串，不影响信用分接口。")
                }
                // 信用分接口一块：状态 + 粘贴框 + 保存查分 + 手动填分 + 删除
                Section {
                    HStack(spacing: 6) {
                        Image(systemName: store.hasCreditCK(accountID: accountID)
                              ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(store.hasCreditCK(accountID: accountID) ? .green : .secondary)
                        Text(store.hasCreditLink(accountID: accountID) ? "已存信用分接口"
                             : (store.hasQQCredit(accountID: accountID) ? "已存扫码登录查信用分"
                                : "没存信用分接口"))
                            .foregroundColor(.secondary)
                    }
                    TextEditor(text: $creditText)
                        .frame(minHeight: 120)
                        .font(.footnote)
                        .autocorrectionDisabled()
                    Button(workingCredit ? "查信用分中…" : "保存并查信用分") { saveCreditAndSync() }
                        .disabled(workingCredit || creditText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    HStack {
                        TextField("手动填信用分，比如 269", text: $manualScore)
                            .keyboardType(.numberPad)
                        Button("保存分数") { saveManual() }
                            .disabled(Int(manualScore.trimmingCharacters(in: .whitespaces)) == nil)
                    }
                    if let creditMessage {
                        Text(creditMessage).foregroundColor(.secondary)
                    }
                    if store.accounts.first(where: { $0.id == accountID })?.creditScore != nil {
                        Button("清除信用分", role: .destructive) {
                            showClearCreditConfirm = true
                        }
                        .alert("清除信用分？", isPresented: $showClearCreditConfirm) {
                            Button("取消", role: .cancel) {}
                            Button("确认清除", role: .destructive) {
                                store.clearCreditScore(accountID: accountID)
                                creditMessage = "已清除，回到未查信用分"
                            }
                        } message: {
                            Text("分数和更新日期会清掉，回到「未查信用分」。已存的信用分接口不动。")
                        }
                    }
                    if store.hasCreditLink(accountID: accountID) {
                        Button("删除已存的信用分接口", role: .destructive) {
                            showDeleteCreditConfirm = true
                        }
                        .alert("删除已存的信用分接口？", isPresented: $showDeleteCreditConfirm) {
                            Button("取消", role: .cancel) {}
                            Button("确认删除", role: .destructive) {
                                store.removeCreditCK(accountID: accountID)
                                creditMessage = "已删除信用分接口"
                            }
                        } message: {
                            Text("删了以后这个号不能同步信用分，要重新抓接口。游戏查询接口不动。")
                        }
                    }
                    if store.accounts.first(where: { $0.id == accountID })?.creditPlatform == "QQ", store.hasQQCredit(accountID: accountID) {
                        Button("删除已存的QQ登录", role: .destructive) {
                            showDeleteQQConfirm = true
                        }
                        .alert("删除已存的QQ登录？", isPresented: $showDeleteQQConfirm) {
                            Button("取消", role: .cancel) {}
                            Button("确认删除", role: .destructive) {
                                store.removeQQCredit(accountID: accountID)
                                creditMessage = "已删除QQ登录"
                            }
                        } message: {
                            Text("删了以后这个号不能用QQ登录查信用分，要重新扫码。")
                        }
                    }
                } header: {
                    Text("把「\(accountName)」的整条信用分CURL 粘贴进来")
                        .textCase(nil)
                } footer: {
                    Text("粘信用分 cURL（query_common_credit）整条进来，保存后查一次。限制社交扫不了码的号用这个，或直接手动填分；低于100会自动标记信用分不足。只存这台手机的钥匙串，不影响游戏查询接口。")
                }
            }
            .navigationTitle("接口同步")
            .keyboardDismissible()
            .navigationBarTitleDisplayMode(.inline)
            // 挂 background 空视图，免得和删除 CK 的 alert 冲突只弹一个
            .background {
                EmptyView()
                    .alert("还不会添加游戏", isPresented: $showCKPickOffAlert) {
                        Button("这次直接勾选添加") { fetchAndPick() }
                        Button("打开开关并勾选添加") {
                            store.ckPickNewGamesEnabled = true
                            fetchAndPick()
                        }
                        Button("取消", role: .cancel) {
                            gameMessage = "接口已保存。开关没开，这次没添加游戏；去「我的」打开「同步时勾选添加新游戏」后，再点同步就能勾选添加。"
                        }
                    } message: {
                        Text("接口已保存。这个号还没添加游戏，「同步时勾选添加新游戏」开关没开（在「我的」里），这样同步不会加游戏。可以去「我的」打开开关，或这次直接勾选添加。")
                    }
            }
            .alert("删除已存的游戏查询接口？", isPresented: $showDeleteCKConfirm) {
                Button("取消", role: .cancel) {}
                Button("确认删除", role: .destructive) {
                    store.removeCK(accountID: accountID)
                    gameMessage = "已删除游戏查询接口"
                }
            } message: {
                Text("删了以后这个号不能同步游戏时间，要重新抓接口。信用分接口不动。")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .sheet(item: $ckSelection) { selection in
                CKSyncPickerView(selection: selection) { updated, added, unregistered in
                    gameMessage = "同步完成，更新了 \(updated) 个，添加了 \(added) 个游戏"
                        + (unregistered > 0 ? "，\(unregistered) 个没注册" : "")
                        + (selection.dnfExactError.map { "\n抗魔准确数没拿到：\($0)" } ?? "")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func saveManual() {
        guard let score = Int(manualScore.trimmingCharacters(in: .whitespaces)),
              (0...1200).contains(score) else {
            creditMessage = "分数填 0 到 1200 的数字"
            return
        }
        store.setManualCreditScore(score, accountID: accountID)
        Haptics.success()
        creditMessage = "信用分 \(score) 已保存"
            + (score < 100 ? "，低于100，已标记信用分不足" : "")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
    }

    // 粘信用分 cURL：存信用分凭证（和游戏接口分开存，不冲掉）并查一次
    private func saveCreditAndSync() {
        guard creditText.contains("query_common_credit") else {
            creditMessage = "没认出链接，粘信用分 cURL（query_common_credit）整条进来；游戏 cURL 粘上面游戏查询接口那块"
            return
        }
        workingCredit = true
        creditMessage = nil
        Task { @MainActor in
            do {
                try store.saveCreditCK(accountID: accountID, text: creditText)
                let score = try await store.syncCredit(accountID: accountID)
                Haptics.success()
                creditMessage = "信用分 \(score)"
                    + (score < 100 ? "，低于100，已标记信用分不足" : "")
                workingCredit = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
            } catch {
                creditMessage = "查分失败，授权可能过期，请重新扫码授权"
                workingCredit = false
            }
        }
    }

    private func saveGameAndSync() {
        guard gameText.contains("getmygamelist") || gameText.contains("get-recent-play-game") else {
            gameMessage = "没认出链接，微信粘 getmygamelist、QQ粘 get-recent-play-game 整条进来；信用分 cURL 粘下面那块"
            return
        }
        workingGame = true
        gameMessage = nil
        Task { @MainActor in
            do {
                try store.saveCK(accountID: accountID, text: gameText)
                let noGames = store.account(accountID)?.games.isEmpty ?? true
                if noGames && !store.ckPickNewGamesEnabled {
                    // 一个游戏都没添加、开关又关着：同步只会更新 0 个，先弹提示
                    workingGame = false
                    showCKPickOffAlert = true
                } else if store.ckPickNewGamesEnabled {
                    await fetchAndPickAsync()
                } else {
                    let result = try await store.syncCK(accountID: accountID)
                    Haptics.success()
                    gameMessage = "同步成功，更新了 \(result.updated) 个已添加游戏"
                        + (result.unregistered > 0
                           ? "，\(result.unregistered) 个没注册" : "")
                        + (result.dnfExactError.map { "\n抗魔准确数没拿到：\($0)" } ?? "")
                    workingGame = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
                }
            } catch {
                gameMessage = error.localizedDescription
                workingGame = false
            }
        }
    }

    // 拉全部游戏列勾选页（开关开、或提示里选这次直接勾选时用）
    private func fetchAndPick() {
        workingGame = true
        gameMessage = nil
        Task { @MainActor in await fetchAndPickAsync() }
    }

    private func fetchAndPickAsync() async {
        do {
            let result = try await store.fetchCKCandidates(accountID: accountID)
            workingGame = false
            if result.candidates.isEmpty {
                gameMessage = "接口没返回游戏，接口可能过期，重新抓一次"
            } else {
                ckSelection = CKSyncSelection(
                    accountID: accountID, accountName: accountName,
                    candidates: result.candidates,
                    unregisteredGameIDs: result.unregisteredGameIDs,
                    dnfExactError: result.dnfExactError)
            }
        } catch {
            gameMessage = error.localizedDescription
            workingGame = false
        }
    }
}

// MARK: - 游戏账单（用户2026-12-28定）：微信领取记录 myorder 接口，
// 每号粘贴一条 cURL 绑账号，同步自动翻页拉完，按天汇总现金。
// 钥匙只存钥匙串，界面不显示 key/uin/Cookie 值；记录存本机，备份带上。

struct GameBillBinding: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var accountID: UUID?
    var accountName: String
    var lastSyncAt: Date?
    // 上次同步失败（多半接口过期）：胶囊变红提醒重抓。可选，旧数据照常读
    var lastSyncFailed: Bool?
}

struct GameBillRecord: Identifiable, Codable, Equatable {
    var id: String
    var accountName: String
    var appName: String
    var prizeName: String
    var amountFen: Int?
    var ctime: Int64
    var state: Int?
    var type: Int?
    var actid: String?
    var date: Date { Date(timeIntervalSince1970: TimeInterval(ctime)) }
}

struct GameBillCredential: Codable {
    var url: String
    var headers: [String: String]
    var method: String
    var body: String?
}

enum GameBillStore {
    private static let service = "com.kiko.gamelogin.gamebill"
    static func save(_ credential: GameBillCredential, bindingID: UUID) throws {
        let data = try JSONEncoder().encode(credential)
        delete(bindingID: bindingID)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: bindingID.uuidString,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else {
            throw GameBillError.human("钥匙串保存失败，再试一次")
        }
    }
    static func load(bindingID: UUID) -> GameBillCredential? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: bindingID.uuidString,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(GameBillCredential.self, from: data)
    }
    static func delete(bindingID: UUID) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: bindingID.uuidString
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum GameBillError: LocalizedError {
    case human(String)
    var errorDescription: String? {
        switch self { case .human(let m): return m }
    }
}

enum GameBillParser {
    // 粘贴整条 myorder cURL：按 shell 规则切词（同 MyOrderTest 真机抓通版），
    // 取地址、-H 头、-b Cookie、方法与请求体。
    // Host/Content-Length/Accept-Encoding 不存：手动设 Accept-Encoding 会让
    // URLSession 不自动解 gzip，返回压缩字节解析失败误报过期（203 的毛病）。
    static func parseCurl(_ text: String) throws -> GameBillCredential {
        let tokens = tokenize(text)
        var urlString: String?
        var headers: [String: String] = [:]
        var method: String?
        var body: String?
        var i = 0
        while i < tokens.count {
            let t = tokens[i]
            switch t {
            case "-H", "--header":
                if i + 1 < tokens.count, let idx = tokens[i + 1].firstIndex(of: ":") {
                    let name = String(tokens[i + 1][..<idx])
                        .trimmingCharacters(in: .whitespaces)
                    let value = String(tokens[i + 1][tokens[i + 1].index(after: idx)...])
                        .trimmingCharacters(in: .whitespaces)
                    if !["host", "content-length", "accept-encoding"]
                        .contains(name.lowercased()) {
                        headers[name] = value
                    }
                    i += 1
                }
            case "-b", "--cookie":
                if i + 1 < tokens.count { headers["Cookie"] = tokens[i + 1]; i += 1 }
            case "-X", "--request":
                if i + 1 < tokens.count { method = tokens[i + 1].uppercased(); i += 1 }
            case "-d", "--data", "--data-raw", "--data-binary", "--data-ascii":
                if i + 1 < tokens.count { body = tokens[i + 1]; i += 1 }
            case "--url":
                if i + 1 < tokens.count { urlString = tokens[i + 1]; i += 1 }
            default:
                if urlString == nil, t.hasPrefix("https://"), t.contains("myorder") {
                    urlString = t
                }
            }
            i += 1
        }
        guard let urlString, urlString.contains("game.weixin.qq.com") else {
            throw GameBillError.human("没认出领取记录接口，把 Stream 里 myorder 那条整条复制为 cURL 再粘贴")
        }
        return GameBillCredential(url: urlString, headers: headers,
                                  method: method ?? (body == nil ? "GET" : "POST"),
                                  body: body)
    }

    // 按 shell 规则切词：单/双引号内不拆，反斜杠续行与 \& 还原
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

    // 只留现金奖品：名字带现金/红包/立减金且金额能解析，或者名字里
    // 直接带「数字+元」金额（回流-2元、回归领2元、3.00元现金这类
    // 没带现金字样的也是钱，228 真机截图漏了这两条）。
    // 粮食×288、荣耀皮肤券、邀请1人、超级加倍、zeny币这类
    // 解析不出金额的道具不进账单。同步拉取和旧记录清理都走这里，
    // 改一处两边一致，旧清理不会把 2 元记录清掉
    static func isCashPrize(_ prizeName: String) -> Bool {
        guard amountFen(from: prizeName) != nil else { return false }
        if prizeName.contains("现金") || prizeName.contains("红包")
            || prizeName.contains("立减金") {
            return true
        }
        return prizeName.range(of: #"[0-9]+(?:\.[0-9]+)?\s*元"#,
                               options: .regularExpression) != nil
    }

    // 金额从奖品名解析：1元现金 / 0.1元现金 / 5毛 / 5角；解析不到返回 nil
    static func amountFen(from prizeName: String) -> Int? {
        let patterns: [(String, Double)] = [
            (#"([0-9]+(?:\.[0-9]+)?)\s*元"#, 100),
            (#"([0-9]+(?:\.[0-9]+)?)\s*[毛角]"#, 10),
        ]
        for (pattern, factor) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let m = regex.firstMatch(in: prizeName,
                                           range: NSRange(prizeName.startIndex..., in: prizeName)),
                  let range = Range(m.range(at: 1), in: prizeName),
                  let value = Double(prizeName[range]) else { continue }
            return Int((value * factor).rounded())
        }
        return nil
    }

    static func moneyText(_ fen: Int) -> String {
        String(format: "%.2f", Double(fen) / 100)
    }
}

enum GameBillFetcher {
    // 逐页拉完：cursor 翻页，拉满 total 或没有下一页停，上限防死循环
    static func fetchAll(credential: GameBillCredential,
                         accountName: String) async throws -> [GameBillRecord] {
        var records: [GameBillRecord] = []
        var rawSeen = 0
        var cursor: String? = "0"
        var seenCursors: Set<String> = []
        var total: Int?
        for _ in 0..<500 {
            guard let current = cursor, !seenCursors.contains(current) else { break }
            seenCursors.insert(current)
            let page = try await fetchPage(credential: credential, cursor: current,
                                           accountName: accountName)
            records.append(contentsOf: page.records)
            rawSeen += page.rawCount
            if let t = page.total { total = t }
            if let total, rawSeen >= total { break }
            if page.rawCount == 0 { break }
            cursor = page.nextCursor
            if cursor == nil || cursor == "0" || cursor == "" { break }
        }
        return records
    }

    // 地址只换 cursor 值，其余原样不动：URLComponents 重组会改 key 编码
    static func urlString(_ original: String, cursor: String) -> String {
        if let regex = try? NSRegularExpression(pattern: "([?&]cursor=)[^&]*"),
           let m = regex.firstMatch(in: original,
                                    range: NSRange(original.startIndex..., in: original)),
           let range = Range(m.range, in: original) {
            let prefix = original[range].hasPrefix("?") ? "?cursor=" : "&cursor="
            return original.replacingCharacters(in: range, with: prefix + cursor)
        }
        return original + (original.contains("?") ? "&" : "?") + "cursor=" + cursor
    }

    // 真实报错：errcode/ret/code + msg/errmsg/message，码和话一起显示；
    // msg 截断并抹掉长数字串，不露 uin/key
    static func serverError(_ dict: [String: Any]) -> (code: Int, msg: String)? {
        var code: Int?
        for key in ["errcode", "ret", "code", "errCode"] {
            if let n = dict[key] as? NSNumber { code = n.intValue; break }
            if let str = dict[key] as? String, let v = Int(str) { code = v; break }
        }
        guard let code, code != 0 else { return nil }
        var msg = ""
        for key in ["errmsg", "msg", "message", "errMsg"] {
            if let str = dict[key] as? String, !str.isEmpty { msg = str; break }
        }
        if let regex = try? NSRegularExpression(pattern: "[0-9]{6,}") {
            msg = regex.stringByReplacingMatches(
                in: msg, range: NSRange(msg.startIndex..., in: msg), withTemplate: "***")
        }
        return (code, String(msg.prefix(60)))
    }

    private static func fetchPage(credential: GameBillCredential, cursor: String,
                                  accountName: String)
        async throws -> (records: [GameBillRecord], nextCursor: String?, total: Int?, rawCount: Int) {
        guard let url = URL(string: urlString(credential.url, cursor: cursor)) else {
            throw GameBillError.human("接口地址不对，重新抓一条粘贴")
        }
        var req = URLRequest(url: url)
        req.httpMethod = credential.method
        req.timeoutInterval = 8
        for (key, value) in credential.headers {
            // 旧存的钥匙也带 Accept-Encoding/Host，发送时再滤一次防 gzip 解不开
            if ["host", "content-length", "accept-encoding"]
                .contains(key.lowercased()) { continue }
            req.setValue(value, forHTTPHeaderField: key)
        }
        if let body = credential.body, !body.isEmpty {
            req.httpBody = Data(body.utf8)
        }
        let data: Data
        let resp: URLResponse
        do {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 8
            (data, resp) = try await URLSession(configuration: config).data(for: req)
        } catch {
            throw GameBillError.human("网络没通，检查网络再同步")
        }
        let httpCode = (resp as? HTTPURLResponse)?.statusCode ?? -1
        guard httpCode == 200 else {
            throw GameBillError.human("接口返回 HTTP \(httpCode)，重新抓一条粘贴换上")
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw GameBillError.human("接口返回的不是账单数据（HTTP 200，\(data.count)字节），重新抓一条粘贴换上")
        }
        if let err = serverError(root) {
            throw GameBillError.human("接口报错 errcode=\(err.code)\(err.msg.isEmpty ? "" : "：\(err.msg)")，重新抓一条粘贴换上")
        }
        guard let payload = root["data"] as? [String: Any] else {
            throw GameBillError.human("接口没返回账单数据，重新抓一条粘贴换上")
        }
        if let err = serverError(payload) {
            throw GameBillError.human("接口报错 errcode=\(err.code)\(err.msg.isEmpty ? "" : "：\(err.msg)")，重新抓一条粘贴换上")
        }
        let list = payload["list"] as? [[String: Any]] ?? []
        // 只留现金记录，zeny币/道具/装备不进账单；待到账现金照常保留
        let records: [GameBillRecord] = list.compactMap { item in
            let prizeName = (item["name"] as? String) ?? ""
            guard GameBillParser.isCashPrize(prizeName) else { return nil }
            let appName = (item["appname"] as? String) ?? "游戏"
            let ctime = (item["ctime"] as? NSNumber)?.int64Value
                ?? Int64(item["ctime"] as? String ?? "") ?? 0
            return GameBillRecord(
                id: "\(accountName)|\(ctime)|\(prizeName)|\(appName)",
                accountName: accountName,
                appName: appName,
                prizeName: prizeName,
                amountFen: GameBillParser.amountFen(from: prizeName),
                ctime: ctime,
                state: (item["state"] as? NSNumber)?.intValue,
                type: (item["type"] as? NSNumber)?.intValue,
                actid: (item["actid"] as? NSNumber)?.stringValue
                    ?? (item["actid"] as? String))
        }
        let nextCursor = (payload["next_cursor"] as? NSNumber)?.stringValue
            ?? (payload["next_cursor"] as? String)
        let total = (payload["total"] as? NSNumber)?.intValue
            ?? Int(payload["total"] as? String ?? "")
        // total 是全部领取条数（含非现金），翻页按原始 list 条数判断，
        // 不能用过滤后现金条数比 total，否则提前停或多翻
        return (records, nextCursor, total, list.count)
    }
}

extension AppStore {
    // 游戏账单绑定与记录存本机 UserDefaults（钥匙在钥匙串，不进这里）
    func loadGameBill() {
        if let data = UserDefaults.standard.data(forKey: "wechatGame.gameBillBindings.v1"),
           let decoded = try? JSONDecoder().decode([GameBillBinding].self, from: data) {
            gameBillBindings = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "wechatGame.gameBillRecords.v1"),
           let decoded = try? JSONDecoder().decode([GameBillRecord].self, from: data) {
            // 只留现金记录，旧的非现金（zeny币/道具等）清掉
            gameBillRecords = decoded
                .filter { GameBillParser.isCashPrize($0.prizeName) }
                .sorted { $0.ctime > $1.ctime }
        }
        refreshGameBillSummary()
    }
    func saveGameBill() {
        if let data = try? JSONEncoder().encode(gameBillBindings) {
            UserDefaults.standard.set(data, forKey: "wechatGame.gameBillBindings.v1")
        }
        if let data = try? JSONEncoder().encode(gameBillRecords) {
            UserDefaults.standard.set(data, forKey: "wechatGame.gameBillRecords.v1")
        }
    }
    // 添加/换接口：同号已有绑定就覆盖钥匙，不新增一条
    func saveGameBillBinding(accountID: UUID?, accountName: String,
                             text: String) throws {
        let credential = try GameBillParser.parseCurl(text)
        let name = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw GameBillError.human("先选这个接口是哪个号的")
        }
        if let index = gameBillBindings.firstIndex(where: {
            ($0.accountID != nil && $0.accountID == accountID)
                || $0.accountName == name
        }) {
            try GameBillStore.save(credential, bindingID: gameBillBindings[index].id)
            gameBillBindings[index].accountID = accountID
            gameBillBindings[index].accountName = name
            gameBillBindings[index].lastSyncFailed = false
        } else {
            let binding = GameBillBinding(accountID: accountID, accountName: name)
            try GameBillStore.save(credential, bindingID: binding.id)
            gameBillBindings.append(binding)
        }
        saveGameBill()
    }
    func deleteGameBillBinding(_ binding: GameBillBinding) {
        GameBillStore.delete(bindingID: binding.id)
        gameBillBindings.removeAll { $0.id == binding.id }
        saveGameBill()
    }
    // 同步全部绑定号：各号同时拉（232，以前逐号排队，一个号接口
    // 过期等15秒，后面全跟着等），单号15秒时限超时记失败跳过；
    // 只加新记录，失败不清已有账单，汇总保留旧值
    @MainActor
    func syncGameBill() async -> (added: Int, failures: [String]) {
        let bindings = gameBillBindings
        let results = await withTaskGroup(
            of: (index: Int, records: [GameBillRecord]?,
                 failure: String?).self
        ) { group in
            for (index, binding) in bindings.enumerated() {
                group.addTask {
                    guard let credential = GameBillStore.load(
                        bindingID: binding.id) else {
                        return (index, nil,
                                "\(binding.accountName)：接口没了，重新粘贴一次")
                    }
                    do {
                        let fetched = try await withGameSyncTimeout(
                            seconds: 15,
                            timeoutError: {
                                GameBillError.human("同步超时，重新抓一条粘贴换上")
                            }
                        ) {
                            try await GameBillFetcher.fetchAll(
                                credential: credential,
                                accountName: binding.accountName)
                        }
                        return (index, fetched, nil)
                    } catch {
                        return (index, nil,
                                "\(binding.accountName)：\(error.localizedDescription)")
                    }
                }
            }
            var collected: [(index: Int, records: [GameBillRecord]?,
                             failure: String?)] = []
            for await r in group { collected.append(r) }
            return collected.sorted { $0.index < $1.index }
        }
        var added = 0
        var failures: [String] = []
        var known = Set(gameBillRecords.map(\.id))
        var merged = gameBillRecords
        for result in results {
            let index = result.index
            guard gameBillBindings.indices.contains(index) else { continue }
            if let fetched = result.records {
                for record in fetched where known.insert(record.id).inserted {
                    merged.append(record)
                    added += 1
                }
                gameBillBindings[index].lastSyncAt = Date()
                gameBillBindings[index].lastSyncFailed = false
            } else {
                gameBillBindings[index].lastSyncFailed = true
                if let failure = result.failure { failures.append(failure) }
            }
        }
        if added > 0 {
            gameBillRecords = merged.sorted { $0.ctime > $1.ctime }
            refreshGameBillSummary()
        }
        saveGameBill()
        return (added, failures)
    }
}

// 游戏账单页：顶部渐变汇总卡 + 同步/添加接口 + 按天分组记录
struct GameBillView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    @State private var showAdd = false
    @State private var syncing = false
    @State private var message: String?
    @State private var toDelete: GameBillBinding?
    // 点号胶囊只看这个号的记录，再点恢复全部；汇总卡始终全部账号
    @State private var selectedAccount: String?
    // 汇总读 store 缓存（232），进页/同步中都显示旧值不归零；
    // 分组只在记录变化时算一次，滑动不重算
    // 行文字在 refresh 预计算好，滑动渲染只读字符串，不查数组不算时间
    struct BillRow: Identifiable {
        let id: String
        let appName: String
        let subtitle: String
        let amountText: String?
        let isPending: Bool
    }
    @State private var groups: [(day: String, title: String, fen: Int,
                                 records: [BillRow])] = []
    @State private var recordCount = 0

    private func refresh() {
        let cal = Calendar.current
        let pendingApps = Set(store.gameBillPendingApps)
        var byDay: [String: (title: String, fen: Int, records: [BillRow])] = [:]
        var order: [String] = []
        for record in store.gameBillRecords {
            // 待到账游戏的现金不计已到账，单独汇总
            let isPending = pendingApps.contains(record.appName)
            let fen = isPending ? 0 : (record.amountFen ?? 0)
            let c = cal.dateComponents([.year, .month, .day, .hour, .minute],
                                       from: record.date)
            if let selectedAccount, record.accountName != selectedAccount {
                continue
            }
            let day = String(format: "%04d-%02d-%02d",
                             c.year ?? 0, c.month ?? 0, c.day ?? 0)
            if byDay[day] == nil {
                byDay[day] = ("\(c.month ?? 0)月\(c.day ?? 0)日", 0, [])
                order.append(day)
            }
            byDay[day]?.fen += fen
            let clock = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
            byDay[day]?.records.append(BillRow(
                id: record.id,
                appName: record.appName,
                subtitle: "\(record.accountName) · \(record.prizeName) · \(clock)",
                amountText: record.amountFen.map {
                    "+\(GameBillParser.moneyText($0))"
                },
                isPending: isPending))
        }
        recordCount = store.gameBillRecords.count
        groups = order.sorted(by: >).map {
            (day: $0, title: byDay[$0]?.title ?? $0,
             fen: byDay[$0]?.fen ?? 0, records: byDay[$0]?.records ?? [])
        }
    }

    var body: some View {
        List {
            Section {
                summaryCard
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        sync()
                    } label: {
                        HStack(spacing: 6) {
                            if syncing { ProgressView().tint(.white) }
                            Text(syncing ? "同步中…" : "同步领取记录")
                                .font(.body.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .foregroundColor(Tokens.onPrimary(dark: colorScheme == .dark))
                        .background(Tokens.primary(dark: colorScheme == .dark),
                                    in: Capsule())
                    }
                    .buttonStyle(PressSpringButtonStyle(scale: 0.97))
                    .disabled(syncing || store.gameBillBindings.isEmpty)
                    .opacity(store.gameBillBindings.isEmpty ? 0.45 : 1)
                    Button {
                        Haptics.tap()
                        showAdd = true
                    } label: {
                        Text("添加接口")
                            .font(.body.weight(.semibold))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 13)
                            .foregroundColor(.primary)
                            .background(Tokens.cardBackground(dark: colorScheme == .dark),
                                        in: Capsule())
                    }
                    .buttonStyle(PressSpringButtonStyle(scale: 0.97))
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 2, trailing: 20))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            if !store.gameBillBindings.isEmpty {
                Section {
                    // 横排小胶囊自动换行：10个号两三行，不占地方。
                    // 点胶囊只看这个号记录，再点恢复全部；长按删接口；
                    // 上次同步失败（接口过期）名字后面小红点
                    ChipFlowLayout(spacing: 8) {
                        ForEach(store.gameBillBindings) { binding in
                            let expired = binding.lastSyncFailed == true
                            let selected = selectedAccount == binding.accountName
                            Button {
                                Haptics.tap()
                                selectedAccount = selected ? nil : binding.accountName
                                refresh()
                            } label: {
                                HStack(spacing: 5) {
                                    Text(binding.accountName)
                                        .font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                    // 失效红点在名字后面（234 用户定版）
                                    if expired {
                                        Circle().fill(Color.red)
                                            .frame(width: 8, height: 8)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .foregroundColor(selected ? .white : .primary)
                                .background(selected
                                            ? Color.black
                                            : Tokens.cardBackground(dark: colorScheme == .dark),
                                            in: Capsule())
                            }
                            .buttonStyle(PressSpringButtonStyle(scale: 0.95))
                            .contextMenu {
                                Button(role: .destructive) {
                                    Haptics.tap()
                                    toDelete = binding
                                } label: {
                                    Label("删除这个接口", systemImage: "trash")
                                }
                            }
                            .accessibilityLabel("\(binding.accountName)接口\(expired ? "已过期" : "")，点按只看这个号记录，长按删除")
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } header: {
                    Text("已绑接口（\(store.gameBillBindings.count)个号）\(selectedAccount.map { " · 只看\($0)" } ?? "")")
                        .textCase(nil)
                }
            }
            if let selectedAccount, groups.isEmpty,
               !store.gameBillRecords.isEmpty {
                Section {
                    Text("\(selectedAccount)还没有现金记录，点同步领取记录拉一次")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            ForEach(groups, id: \.day) { group in
                Section {
                    ForEach(group.records) { record in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(record.appName)
                                        .font(.body.weight(.semibold))
                                        .lineLimit(1)
                                    if record.isPending {
                                        Text("待到账")
                                            .font(.caption2.weight(.bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Color.orange, in: Capsule())
                                    }
                                }
                                Text(record.subtitle)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if let amountText = record.amountText {
                                Text(amountText)
                                    .font(.body.weight(.bold))
                                    .foregroundColor(record.isPending
                                                     ? Color.orange
                                                     : Color(red: 0.13, green: 0.72, blue: 0.35))
                            }
                        }
                        .padding(.vertical, 3)
                        .listRowBackground(Tokens.cardBackground(dark: colorScheme == .dark))
                        .contextMenu {
                            if record.isPending {
                                Button {
                                    Haptics.tap()
                                    store.toggleGameBillPending(appName: record.appName)
                                } label: {
                                    Label("改回已到账", systemImage: "checkmark.circle")
                                }
                            } else {
                                Button {
                                    Haptics.tap()
                                    store.toggleGameBillPending(appName: record.appName)
                                } label: {
                                    Label("这个游戏标为待到账", systemImage: "clock")
                                }
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text(group.title)
                        Spacer()
                        Text("¥\(GameBillParser.moneyText(group.fen))")
                            .foregroundColor(Color(red: 0.13, green: 0.72, blue: 0.35))
                    }
                    .font(.subheadline.weight(.semibold))
                    .textCase(nil)
                }
            }
            ListBottomSpacer()
        }
        .cardList()
        // 整页不透明底：转场时不透出首页内容重叠
        .background(Tokens.pageBackground(dark: colorScheme == .dark)
            .ignoresSafeArea())
        .navigationTitle("游戏账单")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink {
                    GameBillStatsView()
                } label: {
                    Text("统计").font(.body.weight(.semibold))
                }
            }
        }
        // 导航栏底色与页面同色不透明，转场时首页左上角按钮不透出来变淡
        .background(NavigationBarBackgroundFix(dark: colorScheme == .dark))
        .task {
            // 进页立刻算好汇总分组：以前等350ms再刷新，转场后列表
            // 二次排版跳一下显得卡；refresh只遍历记录预计算行文字，
            // 不读盘不解码，进页算一次不卡转场
            refresh()
        }
        .onChange(of: store.gameBillRecords) { _ in refresh() }
        .onChange(of: store.gameBillPendingApps) { _ in refresh() }
        .sheet(isPresented: $showAdd) { AddGameBillBindingView() }
        // 同步结果弹窗：以前只在按钮下小字，用户看不见（234 改）
        .messageAlert("账单同步", message: $message)
        .alert("删除这个接口？", isPresented: Binding(
            get: { toDelete != nil },
            set: { if !$0 { toDelete = nil } })) {
            Button("取消", role: .cancel) { toDelete = nil }
            Button("确认删除", role: .destructive) {
                if let binding = toDelete {
                    if selectedAccount == binding.accountName {
                        selectedAccount = nil
                    }
                    store.deleteGameBillBinding(binding)
                    refresh()
                }
                toDelete = nil
            }
        } message: {
            Text("只删\(toDelete?.accountName ?? "")的接口钥匙，已同步的账单记录保留")
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("累计领取")
                .font(.footnote.weight(.semibold))
                .foregroundColor(.white.opacity(0.85))
            Text("¥ \(GameBillParser.moneyText(store.gameBillTotalFen))")
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            HStack(spacing: 14) {
                Text("今天 ¥\(GameBillParser.moneyText(store.gameBillTodayFen))")
                Text("本月 ¥\(GameBillParser.moneyText(store.gameBillMonthFen))")
                Text("共 \(recordCount) 条")
            }
            .font(.footnote.weight(.semibold))
            .foregroundColor(.white.opacity(0.9))
            if store.gameBillPendingFen > 0 {
                Text("待到账 ¥\(GameBillParser.moneyText(store.gameBillPendingFen))（长按记录可改）")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(colors: [Color(red: 1, green: 0.36, blue: 0.62),
                                    Color(red: 1, green: 0.58, blue: 0.10)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color(red: 1, green: 0.45, blue: 0.45).opacity(0.18),
                radius: 6, y: 3)
    }

    private func sync() {
        guard !syncing else { return }
        syncing = true
        message = nil
        Task { @MainActor in
            defer { syncing = false }
            let result = await store.syncGameBill()
            // 弹窗只看成功/失败，失败只列失效号名（234 用户定版）
            if result.failures.isEmpty {
                message = "同步成功"
            } else {
                let names = result.failures.map {
                    String($0.split(separator: "：", maxSplits: 1).first ?? "")
                }.filter { !$0.isEmpty }
                message = "同步失败\n失效：" + names.joined(separator: "、")
            }
        }
    }

}

// 账单统计页（234）：纯列表无卡片，真头像+名字+累计，失效红点在名字后。
// 235 顶部加本月对比上月：本月/上月/多了少了，进页算一次。
// 每号累计进页算一次存 @State，滑动只读预计算行，不重算不读盘
struct GameBillStatsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.colorScheme) var colorScheme
    struct StatRow: Identifiable {
        let id: UUID
        let account: WeChatAccount?
        let name: String
        let expired: Bool
        let fen: Int
        let totalText: String
        let countText: String
    }
    @State private var rows: [StatRow] = []
    @State private var totalText = "¥0.00"
    @State private var thisMonthText = "¥0.00"
    @State private var lastMonthText = "¥0.00"
    @State private var diffText = "和上月一样"
    @State private var diffFen = 0

    private func refresh() {
        let pendingApps = Set(store.gameBillPendingApps)
        let cal = Calendar.current
        let now = Date()
        let nowC = cal.dateComponents([.year, .month], from: now)
        let lastC = cal.date(byAdding: .month, value: -1, to: now)
            .map { cal.dateComponents([.year, .month], from: $0) }
        var fenByName: [String: Int] = [:]
        var countByName: [String: Int] = [:]
        var thisMonthFen = 0, lastMonthFen = 0
        for record in store.gameBillRecords {
            countByName[record.accountName, default: 0] += 1
            if !pendingApps.contains(record.appName) {
                let fen = record.amountFen ?? 0
                fenByName[record.accountName, default: 0] += fen
                let c = cal.dateComponents([.year, .month], from: record.date)
                if c.year == nowC.year && c.month == nowC.month {
                    thisMonthFen += fen
                } else if let lastC, c.year == lastC.year, c.month == lastC.month {
                    lastMonthFen += fen
                }
            }
        }
        thisMonthText = "¥\(GameBillParser.moneyText(thisMonthFen))"
        lastMonthText = "¥\(GameBillParser.moneyText(lastMonthFen))"
        diffFen = thisMonthFen - lastMonthFen
        if diffFen > 0 {
            diffText = "比上月多 ¥\(GameBillParser.moneyText(diffFen))"
        } else if diffFen < 0 {
            diffText = "比上月少 ¥\(GameBillParser.moneyText(-diffFen))"
        } else {
            diffText = "和上月一样"
        }
        rows = store.gameBillBindings.map { binding in
            let account = store.accounts.first {
                ($0.id == binding.accountID) || $0.name == binding.accountName
            }
            return StatRow(
                id: binding.id, account: account, name: binding.accountName,
                expired: binding.lastSyncFailed == true,
                fen: fenByName[binding.accountName] ?? 0,
                totalText: "¥\(GameBillParser.moneyText(fenByName[binding.accountName] ?? 0))",
                countText: "\(countByName[binding.accountName] ?? 0) 条")
        }.sorted { $0.fen > $1.fen }
        totalText = "¥\(GameBillParser.moneyText(store.gameBillTotalFen))"
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Text("累计").font(.body.weight(.semibold))
                    Spacer()
                    Text(totalText).font(.body.weight(.bold))
                }
                .listRowBackground(Tokens.pageBackground(dark: colorScheme == .dark))
                HStack {
                    Text("本月")
                    Spacer()
                    Text(thisMonthText).font(.body.weight(.bold))
                        .foregroundColor(Color(red: 0.13, green: 0.72, blue: 0.35))
                }
                .listRowBackground(Tokens.pageBackground(dark: colorScheme == .dark))
                HStack {
                    Text("上月")
                    Spacer()
                    Text(lastMonthText).font(.body.weight(.bold))
                        .foregroundColor(.secondary)
                }
                .listRowBackground(Tokens.pageBackground(dark: colorScheme == .dark))
                HStack {
                    Spacer()
                    Text(diffText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(diffFen < 0
                            ? Color(red: 0.72, green: 0.08, blue: 0.10)
                            : Color(red: 0.13, green: 0.72, blue: 0.35))
                }
                .listRowBackground(Tokens.pageBackground(dark: colorScheme == .dark))
            }
            Section {
                ForEach(rows) { row in
                    HStack(spacing: 12) {
                        if let account = row.account {
                            AvatarView(account: account, size: 44, round: true)
                                .equatable()
                        } else {
                            DefaultAvatarView(size: 44, platform: "微信")
                                .clipShape(Circle())
                        }
                        HStack(spacing: 6) {
                            Text(row.name)
                                .font(.body.weight(.semibold)).lineLimit(1)
                            if row.expired {
                                Circle().fill(Color.red)
                                    .frame(width: 8, height: 8)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(row.totalText)
                                .font(.body.weight(.bold))
                                .foregroundColor(Color(red: 0.13, green: 0.72, blue: 0.35))
                            Text(row.countText)
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Tokens.pageBackground(dark: colorScheme == .dark))
                }
            }
            ListBottomSpacer()
        }
        .listStyle(.plain)
        .background(Tokens.pageBackground(dark: colorScheme == .dark).ignoresSafeArea())
        .navigationTitle("统计")
        .navigationBarTitleDisplayMode(.inline)
        .background(NavigationBarBackgroundFix(dark: colorScheme == .dark))
        .task { refresh() }
        .onChange(of: store.gameBillRecords) { _ in refresh() }
        .onChange(of: store.gameBillBindings) { _ in refresh() }
    }
}

// 添加接口：粘贴 cURL + 点选已有账号（也可手动打名字）
struct AddGameBillBindingView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @State private var text = ""
    @State private var selectedAccountID: UUID?
    @State private var manualName = ""
    @State private var errorText: String?
    // 点了已接入的号时的提示（保存会覆盖换新）
    @State private var boundPrompt: String?

    private var chosenName: String {
        if let id = selectedAccountID,
           let account = store.accounts.first(where: { $0.id == id }) {
            return account.name
        }
        return manualName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // 哪个号接了接口：按账号ID对，手动打名绑的按名字对
    private var boundAccountIDs: Set<UUID> {
        Set(store.gameBillBindings.compactMap { $0.accountID })
    }
    private var boundAccountNames: Set<String> {
        Set(store.gameBillBindings.map { $0.accountName })
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 110)
                        .font(.footnote)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("粘贴 myorder 整条 cURL").textCase(nil)
                }
                Section {
                    // 只显示微信号，QQ号不显示（领取记录是微信的）
                    let wechatAccounts = store.accounts.filter { $0.creditPlatform != "QQ" }
                    if wechatAccounts.isEmpty {
                        Text("还没有微信号，下面手动打名字")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    } else {
                        // 微信号自动换行：已接入白底绿边绿点，没接入白底灰字灰边，不写已接/没接
                        let boundIDs = boundAccountIDs
                        let boundNames = boundAccountNames
                        ChipFlowLayout(spacing: 8) {
                            ForEach(wechatAccounts) { account in
                                let bound = boundIDs.contains(account.id)
                                    || boundNames.contains(account.name)
                                let selected = selectedAccountID == account.id
                                Button {
                                    Haptics.tap()
                                    selectedAccountID = account.id
                                    manualName = ""
                                    boundPrompt = bound
                                        ? "「\(account.name)」已接入，保存会覆盖换新，旧账单记录不丢。"
                                        : nil
                                } label: {
                                    HStack(spacing: 6) {
                                        if bound {
                                            Circle()
                                                .fill(selected ? Color.white : Tokens.satisfiedGreen)
                                                .frame(width: 8, height: 8)
                                        }
                                        Text(account.name)
                                            .font(.subheadline.weight(.semibold))
                                            .lineLimit(1)
                                            .fixedSize(horizontal: true, vertical: false)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .foregroundColor(selected ? .white
                                                     : bound ? .primary : .secondary)
                                    .background(selected
                                                ? Color.black
                                                : colorScheme == .dark
                                                ? Tokens.secondaryButtonBackground(dark: true)
                                                : Color.white,
                                                in: Capsule())
                                    .overlay(
                                        Capsule().stroke(
                                            selected ? Color.black
                                                : bound ? Tokens.satisfiedGreen
                                                : Color.secondary.opacity(0.35),
                                            lineWidth: bound && !selected ? 1.5 : 1)
                                    )
                                }
                                .buttonStyle(PressSpringButtonStyle(scale: 0.95))
                            }
                        }
                        .padding(.vertical, 4)
                        if let boundPrompt {
                            Text(boundPrompt)
                                .font(.footnote)
                                .foregroundColor(Tokens.satisfiedGreen)
                        }
                    }
                    TextField("或手动打名字", text: $manualName)
                        .onChange(of: manualName) { value in
                            if !value.isEmpty {
                                selectedAccountID = nil
                                boundPrompt = nil
                            }
                        }
                } header: {
                    Text("这个接口是哪个号的").textCase(nil)
                } footer: {
                    Text("只显示微信号。绿边带绿点的是已接入的号，点它保存会覆盖换新，旧账单记录不丢。")
                }
                if let errorText {
                    Section {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("添加接口")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                  || chosenName.isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func save() {
        do {
            try store.saveGameBillBinding(accountID: selectedAccountID,
                                          accountName: chosenName, text: text)
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// 提示弹窗统一走这里：大视图 body 里不再内联 Binding+Text(?? "")，
// 免得 Swift 编译器在巨型表达式上 type-check 超时（200 版构建失败教训）
extension View {
    func messageAlert(_ title: String, message: Binding<String?>,
                      onOK: (() -> Void)? = nil) -> some View {
        alert(title, isPresented: Binding(
            get: { message.wrappedValue != nil },
            set: { if !$0 { message.wrappedValue = nil } })) {
            Button("好", role: .cancel) {
                message.wrappedValue = nil
                onOK?()
            }
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }

}

func creditUpdatedLine(updated: Date, platform: String?) -> String {
    let c = Calendar.current.dateComponents([.month, .day, .hour, .minute],
                                            from: updated)
    let clock = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    var line = "信用分更新于 \(c.month ?? 0)月\(c.day ?? 0)日 \(clock)"
    if let platform { line += "（\(platform)）" }
    return line
}
