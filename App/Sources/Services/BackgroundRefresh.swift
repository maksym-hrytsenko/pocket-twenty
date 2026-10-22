import BackgroundTasks
import Foundation

/// Opportunistic background refresh that tops up the pending notification buffer.
/// iOS decides when (and whether) to run it, so it is a bonus on top of foreground refreshes.
enum BackgroundRefresh {
    static var identifier: String { (Bundle.main.bundleIdentifier ?? "twenty") + ".refresh" }

    /// Must be called before the app finishes launching.
    @MainActor
    static func register(model: AppModel) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
            schedule()
            let work = Task { @MainActor in
                await model.refresh()
                task.setTaskCompleted(success: true)
            }
            task.expirationHandler = { work.cancel() }
        }
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}
