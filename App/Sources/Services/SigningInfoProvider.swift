import Foundation
import ReminderCore

/// Determines when the installed build stops launching.
///
/// Builds installed from Xcode carry `embedded.mobileprovision` with the exact expiry date
/// (7 days for a free Apple ID). On the simulator there is no profile, so the expiry is
/// estimated from the install date and `fallbackPeriodDays`, rolled forward periodically.
struct SigningInfoProvider {
    var bundle: Bundle = .main

    func current(settings: ReconnectReminderSettings, now: Date) -> SigningInfo? {
        if let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
           let data = try? Data(contentsOf: url),
           let expiry = ProvisioningProfile.expirationDate(from: data) {
            return SigningInfo(expiresAt: expiry, source: .provisioningProfile)
        }

        guard let installDate else { return nil }
        let period = TimeInterval(max(1, settings.fallbackPeriodDays) * 86_400)
        let elapsedPeriods = max(1, (now.timeIntervalSince(installDate) / period).rounded(.up))
        var expiry = installDate.addingTimeInterval(elapsedPeriods * period)
        if expiry <= now { expiry.addTimeInterval(period) }
        return SigningInfo(expiresAt: expiry, source: .estimated)
    }

    /// Xcode rewrites the executable on every install, so its creation date approximates the install date.
    private var installDate: Date? {
        guard let path = bundle.executableURL?.path,
              let attributes = try? FileManager.default.attributesOfItem(atPath: path) else { return nil }
        return attributes[.creationDate] as? Date
    }
}
