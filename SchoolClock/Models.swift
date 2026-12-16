import Foundation
import Combine
import SwiftUI

struct ScheduleItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var startMinutes: Int
    var endMinutes: Int
    var kind: ItemKind = .lesson

    var startText: String { Self.format(startMinutes) }
    var endText: String { Self.format(endMinutes) }

    static func format(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}

enum ItemKind: String, Codable, CaseIterable {
    case lesson = "Lesson"
    case breakTime = "Break"
}

struct DaySchedule: Codable {
    var weekday: Int
    var items: [ScheduleItem]
}

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    case navy = "Navy"
    var id: String { rawValue }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .navy: return .light
        case .dark: return .dark
        }
    }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case blue = "Blue", purple = "Purple", pink = "Pink", green = "Green"
    case red = "Red", orange = "Orange", cyan = "Cyan", brown = "Brown"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .blue: return .blue
        case .purple: return .purple
        case .pink: return .pink
        case .green: return .green
        case .red: return .red
        case .orange: return .orange
        case .cyan: return .cyan
        case .brown: return .brown
        }
    }
}

final class ScheduleStore: ObservableObject {
    @Published var days: [DaySchedule] = [] { didSet { saveDays() } }
    @Published var theme: AppTheme = .dark { didSet { UserDefaults.standard.set(theme.rawValue, forKey: "peraclock.theme") } }
    @Published var accent: AccentChoice = .blue { didSet { UserDefaults.standard.set(accent.rawValue, forKey: "peraclock.accent") } }

    private let scheduleKey = "peraclock.days.v1"

    private let lessonTimes: [(Int, Int)] = [
        (510, 555),  // 08:30–09:15
        (560, 605),  // 09:20–10:05
        (610, 650),  // 10:10–10:50
        (660, 700),  // 11:00–11:40
        (705, 745),  // 11:45–12:25
        (750, 790),  // 12:30–13:10
        (795, 835)   // 13:15–13:55
    ]

    private let weeklySubjects: [Int: [(String, Int)]] = [
        2: [("History",0),("Mathematics",1),("Biology",2),("Civics",3),("PE",4),("Georgian",5)],
        3: [("Art",0),("History",1),("Mathematics",2),("Georgian",3),("Chemistry",4)],
        // Wednesday's first two periods are free: lessons begin in period 3.
        4: [("Mathematics",2),("History",3),("Physics",4),("Georgian",5)],
        5: [("Biology",0),("Mathematics",1),("Georgian",2),("History",3),("Chemistry",4),("English",5)],
        6: [("English",0),("Civics",1),("Russian",2),("Geography",3),("Georgian",4),("German",5),("German",6)]
    ]

    init() {
        if let raw = UserDefaults.standard.string(forKey: "peraclock.theme"), let saved = AppTheme(rawValue: raw) { theme = saved }
        if let raw = UserDefaults.standard.string(forKey: "peraclock.accent"), let saved = AccentChoice(rawValue: raw) { accent = saved }
        if let data = UserDefaults.standard.data(forKey: scheduleKey),
           let saved = try? JSONDecoder().decode([DaySchedule].self, from: data) {
            days = saved
        } else {
            days = weeklySubjects.map { weekday, subjects in
                let items = subjects.map { subject, slot -> ScheduleItem in
                    let time = lessonTimes[slot]
                    return ScheduleItem(title: subject, startMinutes: time.0, endMinutes: time.1)
                }
                return DaySchedule(weekday: weekday, items: items)
            }.sorted { $0.weekday < $1.weekday }
        }
    }

    func items(for weekday: Int) -> [ScheduleItem] {
        days.first(where: { $0.weekday == weekday })?.items.sorted { $0.startMinutes < $1.startMinutes } ?? []
    }

    func setItems(_ items: [ScheduleItem], for weekday: Int) {
        if let index = days.firstIndex(where: { $0.weekday == weekday }) {
            days[index].items = items.sorted { $0.startMinutes < $1.startMinutes }
        } else {
            days.append(DaySchedule(weekday: weekday, items: items.sorted { $0.startMinutes < $1.startMinutes }))
        }
        saveDays()
    }

    private func saveDays() {
        if let data = try? JSONEncoder().encode(days) { UserDefaults.standard.set(data, forKey: scheduleKey) }
    }
}

struct CountdownInfo {
    let title: String
    let subtitle: String
    let target: Date
    let currentTitle: String?
}

enum CountdownEngine {
    static func info(now: Date, store: ScheduleStore) -> CountdownInfo {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: now)
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        let today = store.items(for: weekday)

        if let current = today.first(where: { minute >= $0.startMinutes && minute < $0.endMinutes }) {
            return CountdownInfo(title: "TIME LEFT IN THIS LESSON", subtitle: current.title, target: makeDate(current.endMinutes, on: now), currentTitle: current.title)
        }
        if let next = today.first(where: { $0.startMinutes > minute }) {
            return CountdownInfo(title: "NEXT LESSON", subtitle: "\(next.title) · \(next.startText)", target: makeDate(next.startMinutes, on: now), currentTitle: nil)
        }
        for offset in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            let nextItems = store.items(for: calendar.component(.weekday, from: date))
            if let first = nextItems.first {
                return CountdownInfo(title: "NEXT SCHOOL DAY", subtitle: "\(date.formatted(.dateTime.weekday(.wide))) · \(first.startText)", target: makeDate(first.startMinutes, on: date), currentTitle: nil)
            }
        }
        return CountdownInfo(title: "NO UPCOMING LESSONS", subtitle: "Enjoy your free time", target: now, currentTitle: nil)
    }

    private static func makeDate(_ minutes: Int, on day: Date) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day) ?? day
    }
}
