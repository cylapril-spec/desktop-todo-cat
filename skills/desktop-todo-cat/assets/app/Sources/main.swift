import AppKit
import EventKit
import SwiftUI

// MARK: - Model

struct TodoItem: Identifiable, Hashable {
    let id: String
    let eventIdentifier: String
    var title: String
    var date: Date
    var isDone: Bool
    var isAllDay: Bool
    var note: String
}

// MARK: - Calendar store (EventKit)

final class CalendarStore: ObservableObject {
    @Published var todos: [TodoItem] = []
    @Published var status: String = "准备连接日历…"
    @Published var needsPermission: Bool = false
    @Published var celebrationToken: Int = 0

    private let store = EKEventStore()
    private let cal = Calendar.current
    private let calendarTitle = "WorkBuddy 待办"
    private let metadataTag = "[WorkBuddyTodo:v1]"

    private var calendar: EKCalendar?
    private var timer: Timer?
    private var didSetup = false
    private var observers: [NSObjectProtocol] = []

    deinit {
        timer?.invalidate()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func setup() {
        guard !didSetup else { return }
        didSetup = true
        status = "正在请求日历权限…"

        observers.append(
            NotificationCenter.default.addObserver(
                forName: .EKEventStoreChanged,
                object: store,
                queue: .main
            ) { [weak self] _ in
                self?.refresh()
            }
        )

        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            self.store.requestAccess(to: .event) { [weak self] granted, _ in
                DispatchQueue.main.async {
                    self?.handleAccess(granted: granted)
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self = self, self.timer == nil else { return }
            let auth = EKEventStore.authorizationStatus(for: .event)
            if auth == .authorized {
                self.handleAccess(granted: true)
            } else if auth == .denied || auth == .restricted {
                self.handleAccess(granted: false)
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self = self, self.timer == nil else { return }
            if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
                self.status = "请手动授权日历"
                self.needsPermission = true
            }
        }
    }

    private func handleAccess(granted: Bool) {
        if !granted {
            status = "需要日历权限"
            needsPermission = true
            return
        }
        needsPermission = false
        resolveCalendar()
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func retryAccess() {
        timer?.invalidate()
        timer = nil
        didSetup = false
        setup()
    }

    private func resolveCalendar() {
        if let existing = store.calendars(for: .event).first(where: { $0.title == calendarTitle }) {
            calendar = existing
            return
        }

        let newCalendar = EKCalendar(for: .event, eventStore: store)
        newCalendar.title = calendarTitle

        guard let source =
                store.sources.first(where: { $0.sourceType == .calDAV && $0.title.localizedCaseInsensitiveContains("icloud") })
                ?? store.sources.first(where: { $0.sourceType == .local })
                ?? store.sources.first
        else {
            status = "找不到可用的日历账户"
            return
        }

        newCalendar.source = source
        newCalendar.cgColor = NSColor.systemBlue.cgColor

        do {
            try store.saveCalendar(newCalendar, commit: true)
            calendar = newCalendar
        } catch {
            status = "日历创建失败"
        }
    }

    func refresh() {
        if calendar == nil && EKEventStore.authorizationStatus(for: .event) == .authorized {
            resolveCalendar()
        }
        guard let calendar = calendar else { return }

        let todayStart = cal.startOfDay(for: Date())
        guard let from = cal.date(byAdding: .day, value: -120, to: todayStart),
              let to = cal.date(byAdding: .day, value: 1, to: todayStart)
        else { return }

        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: [calendar])
        let events = store.events(matching: predicate)

        var result: [TodoItem] = []
        for event in events {
            guard let title = event.title,
                  !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { continue }

            let meta = parseMetadata(event.notes)
            let itemDay = cal.startOfDay(for: event.startDate)
            let isToday = cal.isDate(itemDay, inSameDayAs: todayStart)
            let isPast = itemDay < todayStart
            guard isToday || (isPast && !meta.done) else { continue }

            result.append(
                TodoItem(
                    id: meta.id ?? event.calendarItemIdentifier,
                    eventIdentifier: event.calendarItemIdentifier,
                    title: title,
                    date: event.startDate,
                    isDone: meta.done,
                    isAllDay: event.isAllDay,
                    note: meta.cleanNotes
                )
            )
        }

        result.sort { a, b in
            let aToday = cal.isDate(a.date, inSameDayAs: todayStart)
            let bToday = cal.isDate(b.date, inSameDayAs: todayStart)
            if aToday != bToday { return aToday }
            if a.isDone != b.isDone { return !a.isDone }
            return a.date < b.date
        }

        DispatchQueue.main.async {
            self.todos = result
            self.status = "已同步 · \(self.timeString())"
        }
    }

    func add(title: String, date: Date) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if calendar == nil && EKEventStore.authorizationStatus(for: .event) == .authorized {
            resolveCalendar()
        }
        guard let calendar = calendar else {
            status = "日历尚未准备好"
            return
        }

        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = trimmed
        let dayStart = cal.startOfDay(for: date)
        event.isAllDay = true
        event.startDate = dayStart
        event.endDate = cal.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
        event.notes = makeNotes(id: UUID().uuidString, done: false, userNotes: "")

        do {
            try store.save(event, span: .thisEvent, commit: true)
            refresh()
        } catch {
            status = "添加失败，请检查日历权限"
        }
    }

    func toggle(_ item: TodoItem) {
        guard let event = findEvent(for: item) else {
            status = "找不到对应日程"
            return
        }
        let meta = parseMetadata(event.notes)
        let willComplete = !item.isDone
        event.notes = makeNotes(id: item.id, done: willComplete, userNotes: meta.cleanNotes)
        save(event, failure: "更新失败")
        if willComplete {
            celebrationToken += 1
        }
    }

    func rename(_ item: TodoItem, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let event = findEvent(for: item) else { return }
        event.title = trimmed
        save(event, failure: "重命名失败")
    }

    func remove(_ item: TodoItem) {
        guard let event = findEvent(for: item) else { return }
        do {
            try store.remove(event, span: .thisEvent, commit: true)
            refresh()
        } catch {
            status = "删除失败"
        }
    }

    private func save(_ event: EKEvent, failure: String) {
        do {
            try store.save(event, span: .thisEvent, commit: true)
            refresh()
        } catch {
            status = failure
        }
    }

    private func findEvent(for item: TodoItem) -> EKEvent? {
        if !item.eventIdentifier.isEmpty,
           let event = store.event(withIdentifier: item.eventIdentifier) {
            return event
        }
        let from = cal.date(byAdding: .year, value: -2, to: Date()) ?? Date()
        let to = cal.date(byAdding: .year, value: 2, to: Date()) ?? Date()
        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: calendar.map { [$0] })
        return store.events(matching: predicate).first { parseMetadata($0.notes).id == item.id }
    }

    private func parseMetadata(_ notes: String?) -> (id: String?, done: Bool, cleanNotes: String) {
        guard let notes, notes.contains(metadataTag) else {
            return (nil, false, notes ?? "")
        }

        var id: String?
        var done = false
        var inMetadata = false
        var cleanLines: [String] = []

        for raw in notes.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if line.hasPrefix(metadataTag) {
                inMetadata = true
                continue
            }
            if inMetadata {
                if line.hasPrefix("id=") {
                    id = String(line.dropFirst(3))
                } else if line.hasPrefix("done=") {
                    done = line.hasSuffix("1")
                }
                continue
            }
            cleanLines.append(line)
        }

        let clean = cleanLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return (id, done, clean)
    }

    private func makeNotes(id: String, done: Bool, userNotes: String) -> String {
        let base = userNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let block = "\(metadataTag)\nid=\(id)\ndone=\(done ? "1" : "0")"
        return base.isEmpty ? block : "\(base)\n\n\(block)"
    }

    private func timeString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: Date())
    }
}
