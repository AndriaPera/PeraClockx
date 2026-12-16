import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ScheduleStore
    @State private var now = Date()
    @State private var showingEditor = false
    @State private var selectedDay = Calendar.current.component(.weekday, from: Date())
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let weekdays = [(1,"Sunday"),(2,"Monday"),(3,"Tuesday"),(4,"Wednesday"),(5,"Thursday"),(6,"Friday"),(7,"Saturday")]
    private var info: CountdownInfo { CountdownEngine.info(now: now, store: store) }

    var body: some View {
        TabView {
            homeTab
                .tabItem { Label("Home", systemImage: "house") }
            lessonsTab
                .tabItem { Label("Lessons", systemImage: "calendar") }
            settingsTab
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .onReceive(timer) { now = $0 }
        .sheet(isPresented: $showingEditor) { ScheduleEditor().environmentObject(store) }
    }

    private var homeTab: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(now.formatted(date: .complete, time: .omitted).uppercased())
                            .font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(.secondary)
                        Text(now.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 54, weight: .light, design: .rounded)).monospacedDigit()
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(info.title).font(.caption.weight(.bold)).tracking(1.2).foregroundStyle(.secondary)
                        Text(countdown(to: info.target))
                            .font(.system(size: 42, weight: .medium, design: .rounded)).monospacedDigit().minimumScaleFactor(0.7).lineLimit(1)
                        Text(info.subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(22)
                    .background(store.accent.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 24))
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Today's lessons").font(.title3.weight(.semibold))
                            Spacer()
                            Button("Edit") { showingEditor = true }
                        }
                        let items = store.items(for: Calendar.current.component(.weekday, from: now))
                        if items.isEmpty { Text("No lessons scheduled today.").foregroundStyle(.secondary) }
                        ForEach(items) { item in lessonRow(item, highlighted: isCurrent(item, at: now)) }
                    }
                }.padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("PeraClock")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showingEditor = true } label: { Image(systemName: "slider.horizontal.3") } } }
        }
    }

    private var lessonsTab: some View {
        NavigationStack {
            List {
                Picker("Day", selection: $selectedDay) {
                    ForEach(weekdays, id: \.0) { Text($0.1).tag($0.0) }
                }
                .pickerStyle(.menu)
                let items = store.items(for: selectedDay)
                if items.isEmpty {
                    Text("No lessons scheduled.").foregroundStyle(.secondary)
                } else {
                    ForEach(items) { item in lessonRow(item, highlighted: selectedDay == Calendar.current.component(.weekday, from: now) && isCurrent(item, at: now)) }
                }
            }
            .navigationTitle("Weekly lessons")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Edit") { showingEditor = true } } }
        }
    }

    private var settingsTab: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $store.theme) {
                        ForEach(AppTheme.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Accent color", selection: $store.accent) {
                        ForEach(AccentChoice.allCases) { choice in
                            HStack { Circle().fill(choice.color).frame(width: 12, height: 12); Text(choice.rawValue) }.tag(choice)
                        }
                    }
                }
                Section("Timetable") {
                    Button { showingEditor = true } label: { Label("Edit weekly timetable", systemImage: "calendar.badge.clock") }
                }
                Section {
                    Text("Your timetable and appearance settings are saved on this iPhone and work offline.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }

    private func lessonRow(_ item: ScheduleItem, highlighted: Bool) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(highlighted ? store.accent.color : store.accent.color.opacity(0.35))
                .frame(width: 4, height: 42)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.body.weight(highlighted ? .semibold : .medium))
                Text("\(item.startText) – \(item.endText)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if highlighted {
                Text("NOW").font(.caption2.weight(.bold)).tracking(0.8)
                    .foregroundStyle(store.accent.color).padding(.horizontal, 9).padding(.vertical, 5)
                    .background(store.accent.color.opacity(0.12), in: Capsule())
            }
        }
        .padding(.vertical, 5)
        .listRowBackground(highlighted ? store.accent.color.opacity(0.10) : Color.clear)
    }

    private func isCurrent(_ item: ScheduleItem, at date: Date) -> Bool {
        let minute = Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date)
        return minute >= item.startMinutes && minute < item.endMinutes
    }

    private func countdown(to target: Date) -> String {
        let seconds = max(0, Int(target.timeIntervalSince(now)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }
}
