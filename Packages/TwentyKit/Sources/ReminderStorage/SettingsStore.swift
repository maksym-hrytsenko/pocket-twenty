import Foundation
import ReminderCore

/// Persists settings and the current session as JSON in `UserDefaults`.
public final class SettingsStore {
    private enum Key {
        static let settings = "settings.v1"
        static let session = "session.v1"
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadSettings() -> AppSettings {
        load(AppSettings.self, key: Key.settings) ?? .default
    }

    public func saveSettings(_ settings: AppSettings) {
        save(settings, key: Key.settings)
    }

    public func loadSession() -> Session? {
        load(Session.self, key: Key.session)
    }

    public func saveSession(_ session: Session?) {
        guard let session else {
            defaults.removeObject(forKey: Key.session)
            return
        }
        save(session, key: Key.session)
    }

    private func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }
}
