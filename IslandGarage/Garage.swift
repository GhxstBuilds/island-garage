import SwiftUI
import ActivityKit
import UserNotifications
import Combine

@MainActor
final class Garage: ObservableObject {
    typealias Session = Activity<GarageAttributes>
    @Published private(set) var data: GarageData
    @Published private(set) var running = false
    @Published private(set) var busy = false
    @Published var message: String?
    private var activity: Session?
    private var observers = Set<AnyCancellable>()
    private var rotationSeconds = 0
    private var lastPush = Date.distantPast
    private var pendingUpdate: Task<Void, Never>?
    private var reminderTask: Task<Void, Never>?
    private let key = "garage.v3"
    private let center = UNUserNotificationCenter.current()

    init() {
        data = UserDefaults.standard.data(forKey: key).flatMap {
            try? JSONDecoder().decode(GarageData.self, from: $0)
        } ?? GarageData()
        UIDevice.current.isBatteryMonitoringEnabled = true
        activity = Session.activities.first
        running = activity != nil
        mutate { state in
            state.restore()
            if let activity { state.dash.startedAt = activity.content.state.startedAt }
            readBattery(&state)
        }
        for name in [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification] {
            NotificationCenter.default.publisher(for: name)
                .receive(on: RunLoop.main).sink { [weak self] _ in self?.syncBattery() }
                .store(in: &observers)
        }
        schedule()
    }

    private func readBattery(_ state: inout GarageData) {
        let device = UIDevice.current
        let value = device.batteryLevel
        if value >= 0 { state.dash.batteryLevel = min(100, Int((value * 100).rounded())) }
        state.dash.isCharging = device.batteryState == .charging || device.batteryState == .full
    }

    func syncBattery() { mutate { readBattery(&$0) } }

    func tick(force: Bool = false) {
        if running && !Session.activities.contains(where: { $0.id == activity?.id }) {
            activity = nil
            running = false
            schedule()
        }
        // Count foreground timer pulses only. Suspended time still belongs to the selected car.
        if !force && data.shuffle != .off {
            rotationSeconds += 10
            if rotationSeconds >= 300 {
                rotationSeconds = 0
                mutate { $0.rotate() }
                return
            }
        }
        if force || data.cruiseAnchorDate != nil || (running && Date().timeIntervalSince(lastPush) >= 60) {
            mutate(push: force || Date().timeIntervalSince(lastPush) >= 60) { _ in }
        }
    }

    func binding<T>(_ path: WritableKeyPath<GarageData, T>) -> Binding<T> {
        Binding(get: { self.data[keyPath: path] }, set: { newValue in
            self.mutate { $0[keyPath: path] = newValue }
        })
    }

    func mutate(push: Bool = true, _ edit: (inout GarageData) -> Void) {
        let now = Date()
        var next = data
        next.settle(now)
        edit(&next)
        readBattery(&next)
        next.anchor(now)
        if next.dash.build != data.dash.build { next.remember() }
        if next.shuffle != data.shuffle || next.dash.build != data.dash.build { rotationSeconds = 0 }
        let reminderChanged = next.reminder != data.reminder
        data = next
        if let bytes = try? JSONEncoder().encode(next) { UserDefaults.standard.set(bytes, forKey: key) }
        if reminderChanged { schedule() }
        guard push, let activity, !busy else { return }
        lastPush = now
        pendingUpdate?.cancel()
        pendingUpdate = Task {
            // Coalesce typing and continuous paint picker changes before updating ActivityKit.
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            await activity.update(ActivityContent(state: next.dash, staleDate: nil))
        }
    }

    func star(_ id: String) {
        mutate(push: false) { $0.toggleFavorite(id) }
    }

    func shuffle() {
        if data.shuffle == .dream && data.slots.compactMap({ $0 }).isEmpty {
            message = "Save a build in a Dream Garage slot first."
        } else { mutate { $0.rotate() } }
    }

    func session(start: Bool) {
        guard !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            await pendingUpdate?.value
            for old in Session.activities { await old.end(nil, dismissalPolicy: .immediate) }
            activity = nil
            running = false
            defer { schedule() }
            guard start else { return }
            guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                message = "Enable Live Activities for Island Garage in Settings."
                return
            }
            mutate { state in
                readBattery(&state)
                state.dash.startedAt = Date()
            }
            do {
                activity = try Session.request(attributes: GarageAttributes(),
                    content: ActivityContent(state: data.dash, staleDate: nil), pushType: nil)
                running = true
                lastPush = Date()
            } catch { message = error.localizedDescription }
        }
    }

    private func schedule() {
        let previous = reminderTask
        previous?.cancel()
        reminderTask = Task {
            await previous?.value
            center.removePendingNotificationRequests(withIdentifiers: [Reminder.id])
            guard data.reminder, !Task.isCancelled else { return }
            do {
                let allowed = try await center.requestAuthorization(options: [.alert])
                guard !Task.isCancelled else { return }
                guard allowed else {
                    mutate { $0.reminder = false }
                    message = "Allow notifications in Settings to receive refresh reminders."
                    return
                }
                guard running else { return }
                let delay = data.dash.startedAt.addingTimeInterval(27900).timeIntervalSinceNow
                guard delay > 0 else { return }
                let content = UNMutableNotificationContent()
                content.title = "Island Garage"
                content.body = "Time for a pit stop — tap to refresh your Dynamic Island car for another 8 hours"
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
                try await center.add(UNNotificationRequest(identifier: Reminder.id, content: content, trigger: trigger))
            } catch { if !Task.isCancelled { message = error.localizedDescription } }
        }
    }
}
