import SwiftUI
import UserNotifications
import Combine

final class Reminder: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static let id = "pit-stop"
    static let refresh = CurrentValueSubject<Bool, Never>(false)

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void) {
        DispatchQueue.main.async { Reminder.refresh.send(true) }
        completionHandler()
    }
}

@main
@MainActor
struct IslandGarageApp: App {
    @UIApplicationDelegateAdaptor(Reminder.self) var delegate
    @StateObject private var garage = Garage()
    @Environment(\.scenePhase) private var phase
    private let pulse = Timer.publish(every: 10, on: .main, in: .common).autoconnect()

    var body: some Scene {
        WindowGroup {
            ContentView(garage: garage)
                .preferredColorScheme(.dark)
                .tint(.cyan)
                .onReceive(pulse) { _ in if phase == .active { garage.tick() } }
                .onChange(of: phase) { value in
                    if value == .active { garage.syncBattery() }
                    garage.tick(force: true)
                    if value == .active && Reminder.refresh.value { refresh() }
                }
                .onReceive(Reminder.refresh) { tapped in
                    if tapped && phase == .active { refresh() }
                }
        }
    }

    private func refresh() {
        Reminder.refresh.send(false)
        garage.session(start: true)
    }
}
