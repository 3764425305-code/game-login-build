import SwiftUI
import BackgroundTasks

@main
struct GameLoginApp: App {
    @StateObject private var store: AppStore

    // 每天凌晨 0 点自动查信用分的后台任务标识，
    // 须与 Info.plist 的 BGTaskSchedulerPermittedIdentifiers 一致
    static let creditRefreshTaskID = "com.kiko.gamelogin.creditrefresh"

    init() {
        let store = AppStore()
        _store = StateObject(wrappedValue: store)
        // 注册后台刷新：系统在凌晨 0 点之后放行时查一次信用分。
        // iOS 不保证准点，电量/使用习惯会影响放行时间；
        // App 开着跨 0 点由 ContentView 的定时任务准点查，
        // 第二天第一次打开也会补查（runDailyCreditCheckIfNeeded 里判重）。
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.creditRefreshTaskID,
            using: nil
        ) { [store] task in
            Self.scheduleCreditRefresh()
            let work = Task { @MainActor in
                await store.runDailyCreditCheckIfNeeded()
                task.setTaskCompleted(success: true)
            }
            task.expirationHandler = {
                work.cancel()
                task.setTaskCompleted(success: false)
            }
        }
        Self.scheduleCreditRefresh()
    }

    // 排到下一个凌晨 0 点（earliestBeginDate 是最早时间，系统可能延后）
    static func scheduleCreditRefresh() {
        let request = BGAppRefreshTaskRequest(
            identifier: creditRefreshTaskID)
        request.earliestBeginDate = Calendar.current.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime)
        try? BGTaskScheduler.shared.submit(request)
    }

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store)
                .tint(Tokens.primary(dark: false))
        }
    }
}
