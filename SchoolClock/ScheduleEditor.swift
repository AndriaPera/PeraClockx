import SwiftUI

struct ScheduleEditor: View {
    @EnvironmentObject private var store: ScheduleStore
    @Environment(\.dismiss) private var dismiss
    @State private var day = Calendar.current.component(.weekday, from: Date())
    @State private var items: [ScheduleItem] = []
    @State private var showingAdd = false
    private let days = [(1,"Sunday"),(2,"Monday"),(3,"Tuesday"),(4,"Wednesday"),(5,"Thursday"),(6,"Friday"),(7,"Saturday")]

    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    Picker("Weekday", selection: $day) {
                        ForEach(days, id: \.0) { Text($0.1).tag($0.0) }
                    }
                    .onChange(of: day) { newDay in items = store.items(for: newDay) }
                }
                Section("Lessons") {
                    if items.isEmpty { Text("No lessons added for this day.").foregroundStyle(.secondary) }
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.title).font(.body.weight(.medium))
                            Text("\(item.startText) – \(item.endText)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in items.remove(atOffsets: offsets); store.setItems(items, for: day) }
                    Button { showingAdd = true } label: { Label("Add lesson", systemImage: "plus") }
                }
            }
            .navigationTitle("Edit timetable")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.setItems(items, for: day); dismiss() }.fontWeight(.semibold) }
            }
            .onAppear { items = store.items(for: day) }
            .sheet(isPresented: $showingAdd) {
                AddScheduleItem { item in
                    items.append(item)
                    items.sort { $0.startMinutes < $1.startMinutes }
                    store.setItems(items, for: day)
                }
            }
        }
    }
}

struct AddScheduleItem: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = "Lesson"
    @State private var start = Calendar.current.date(from: DateComponents(hour: 8, minute: 30)) ?? Date()
    @State private var end = Calendar.current.date(from: DateComponents(hour: 9, minute: 15)) ?? Date()
    var onAdd: (ScheduleItem) -> Void

    private var startMinutes: Int { Calendar.current.component(.hour, from: start) * 60 + Calendar.current.component(.minute, from: start) }
    private var endMinutes: Int { Calendar.current.component(.hour, from: end) * 60 + Calendar.current.component(.minute, from: end) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Lesson") { TextField("Subject", text: $title) }
                Section("Time") {
                    DatePicker("Starts", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("Ends", selection: $end, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle("New lesson")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        onAdd(ScheduleItem(title: name.isEmpty ? "Lesson" : name, startMinutes: startMinutes, endMinutes: endMinutes))
                        dismiss()
                    }
                    .disabled(endMinutes <= startMinutes)
                }
            }
        }
    }
}
