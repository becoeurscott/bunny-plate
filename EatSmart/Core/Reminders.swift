import Foundation

/// When someone wants to hear from the app. Everything is off until they switch it on.
struct ReminderSettings: Codable, Equatable {
    var on = false
    /// Minutes after midnight for each meal. A meal that isn't here has no reminder.
    var times: [String: Int] = Self.usual

    static let usual = [MealType.breakfast.rawValue: 8 * 60, MealType.lunch.rawValue: 12 * 60 + 30, MealType.dinner.rawValue: 19 * 60]
    static func usualTime(_ meal: MealType) -> Int { usual[meal.rawValue] ?? 16 * 60 }

    func time(_ meal: MealType) -> Int? { times[meal.rawValue] }
}

struct Reminder: Equatable {
    var id: String
    var date: Date
    var title: String
    var body: String
}

enum ReminderPlanner {
    /// Days ahead. After a week without opening the app, the reminders stop by themselves.
    static let daysAhead = 7

    /// One reminder per meal kind and day. Meals already eaten and times already gone are left out.
    static func plan(_ days: [PlanDay], settings: ReminderSettings, now: Date, calendar: Calendar = .current,
                     title: (String) -> String?) -> [Reminder] {
        guard settings.on else { return [] }
        let today = calendar.startOfDay(for: now)
        guard let end = calendar.date(byAdding: .day, value: daysAhead, to: today) else { return [] }
        var out: [Reminder] = []
        for day in days {
            let date = calendar.startOfDay(for: day.date)
            guard date >= today, date < end else { continue }
            for kind in MealType.allCases {
                guard let minutes = settings.time(kind),
                      let meal = day.meals.first(where: { $0.meal == kind && !$0.done && $0.own == nil }),
                      let name = title(meal.recipeID),
                      let when = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date),
                      when > now else { continue }
                out.append(Reminder(id: "meal-\(day.id)-\(kind.rawValue)", date: when,
                                    title: "\(kind.label) idea", body: "\(name), if you fancy it."))
            }
        }
        return out.sorted { $0.date < $1.date }
    }
}
