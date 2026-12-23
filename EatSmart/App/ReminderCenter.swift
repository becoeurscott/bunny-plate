import SwiftUI
import UserNotifications

/// Puts the planned reminders on the iPhone. Nothing leaves the device.
@MainActor
enum ReminderCenter {
    private static let center = UNUserNotificationCenter.current()
    private static var running: Task<Void, Never>?

    /// Asks once, and only after someone switches reminders on.
    static func ask() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false }

    static func blocked() async -> Bool { await center.notificationSettings().authorizationStatus == .denied }

    /// Replaces what was scheduled. Calls run one after another, so the latest always wins.
    static func update(_ reminders: [Reminder]) {
        let before = running
        running = Task {
            await before?.value
            let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("meal-") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            for r in reminders {
                let content = UNMutableNotificationContent()
                content.title = r.title; content.body = r.body; content.sound = .default
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: r.date)
                try? await center.add(UNNotificationRequest(identifier: r.id, content: content,
                                                            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
        }
    }
}

struct RemindersView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var blocked = false

    private func on(_ meal: MealType) -> Binding<Bool> {
        Binding(get: { store.reminders.time(meal) != nil },
                set: { store.reminders.times[meal.rawValue] = $0 ? ReminderSettings.usualTime(meal) : nil })
    }
    private func time(_ meal: MealType) -> Binding<Date> {
        Binding(get: {
            let m = store.reminders.time(meal) ?? ReminderSettings.usualTime(meal)
            return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
        }, set: {
            let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
            store.reminders.times[meal.rawValue] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        })
    }

    var body: some View {
        Form {
            Section {
                Toggle("Meal reminders", isOn: Binding(get: { store.reminders.on }, set: { want in
                    guard want else { store.reminders.on = false; return }
                    Task {
                        let allowed = await ReminderCenter.ask()
                        store.reminders.on = allowed
                        blocked = !allowed
                    }
                }))
            } footer: {
                Text("A gentle idea at mealtimes, never an order. Meals you've ticked off stay quiet, and if you don't open the app for a week the reminders stop.")
            }
            if blocked {
                Section {
                    Button("Open iPhone Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                } footer: {
                    Text("Notifications are off for Bunny Plate. Allow them in Settings to get reminders.")
                }
            }
            if store.reminders.on {
                Section("Remind me about") {
                    ForEach(MealType.allCases) { meal in
                        Toggle(isOn: on(meal)) { Label(meal.label, systemImage: meal.symbol) }
                        if store.reminders.time(meal) != nil {
                            DatePicker("\(meal.label) time", selection: time(meal), displayedComponents: .hourAndMinute)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .joyBackground(.sky)
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) { blocked = await ReminderCenter.blocked() }
    }
}
