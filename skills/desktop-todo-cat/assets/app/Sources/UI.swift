import AppKit
import SwiftUI

// MARK: - Design tokens (cream + pastel cards)

private enum Palette {
    static let bg = Color(red: 0.98, green: 0.965, blue: 0.91)
    static let ink = Color(red: 0.10, green: 0.10, blue: 0.11)
    static let muted = Color(red: 0.55, green: 0.53, blue: 0.50)
    static let pink = Color(red: 0.96, green: 0.66, blue: 0.78)
    static let beige = Color(red: 0.94, green: 0.90, blue: 0.82)
    static let lavender = Color(red: 0.79, green: 0.80, blue: 0.95)
    static let sky = Color(red: 0.76, green: 0.82, blue: 0.95)
    static let rose = Color(red: 0.97, green: 0.80, blue: 0.85)
    static let butter = Color(red: 0.98, green: 0.90, blue: 0.65)
}

// MARK: - Pixel cat

private struct PixelCat: View {
    enum Mood {
        case sleepy, focused, happy, celebrating
    }

    let mood: Mood

    // Black-silhouette kitten girl, traced from the reference image.
    // "#" = ink silhouette, "w" = white eye glint, "p" = pink nose / mouth.
    private let base = [
        "...##.....##....",
        "...###...###....",
        "...#########....",
        "..###########...",
        ".#############..",
        ".#############..",
        ".####.####.###..",
        ".####.####.###..",
        ".#############..",
        "................",
        "....#######.....",
        "...########.....",
        "...########.....",
        ".#.##.##.##....."
    ]

    private var rows: [String] {
        var result = base
        switch mood {
        case .sleepy:
            result[6] = ".##ww######ww##."
            result[7] = ".#############.."
            result[8] = ".######p######.."
        case .focused:
            result[6] = ".####w####w###.."
            result[7] = ".####w####w###.."
            result[8] = ".######p######.."
        case .happy, .celebrating:
            result[6] = ".###ww####ww###."
            result[7] = ".####ww##ww####."
            result[8] = ".######p######.."
            result[9] = "......#pp#......"
        }
        return result
    }

    var body: some View {
        VStack(spacing: 0.7) {
            ForEach(Array(rows.indices), id: \.self) { index in
                HStack(spacing: 0.7) {
                    ForEach(Array(pixels(rows[index]).enumerated()), id: \.offset) { _, cell in
                        Rectangle()
                            .fill(color(for: cell))
                            .frame(width: 2.9, height: 2.9)
                    }
                }
            }
        }
    }

    private func pixels(_ row: String) -> [Character] {
        let chars = Array(row)
        if chars.count == 16 { return chars }
        if chars.count > 16 { return Array(chars.prefix(16)) }
        return chars + Array(repeating: ".", count: 16 - chars.count)
    }

    private func color(for cell: Character) -> Color {
        switch cell {
        case "#": return Palette.ink
        case "w": return Color.white
        case "p": return Palette.pink
        default: return Color.clear
        }
    }
}

// MARK: - Pixel speech bubble

private struct PixelBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let u: CGFloat = 4
        let r = rect.insetBy(dx: 1.5, dy: 1.5)
        let x0 = r.minX
        let y0 = r.minY
        let x1 = r.maxX - u * 2
        let y1 = r.maxY
        let tailTop = y0 + (y1 - y0) * 0.58
        let tailBottom = tailTop + u * 2

        var p = Path()
        p.move(to: CGPoint(x: x0 + u, y: y0))
        p.addLine(to: CGPoint(x: x1 - u, y: y0))
        p.addLine(to: CGPoint(x: x1 - u, y: y0 + u))
        p.addLine(to: CGPoint(x: x1, y: y0 + u))
        p.addLine(to: CGPoint(x: x1, y: tailTop))
        p.addLine(to: CGPoint(x: x1 + u, y: tailTop))
        p.addLine(to: CGPoint(x: x1 + u, y: tailBottom))
        p.addLine(to: CGPoint(x: x1, y: tailBottom))
        p.addLine(to: CGPoint(x: x1, y: y1 - u))
        p.addLine(to: CGPoint(x: x1 - u, y: y1 - u))
        p.addLine(to: CGPoint(x: x1 - u, y: y1))
        p.addLine(to: CGPoint(x: x0 + u, y: y1))
        p.addLine(to: CGPoint(x: x0 + u, y: y1 - u))
        p.addLine(to: CGPoint(x: x0, y: y1 - u))
        p.addLine(to: CGPoint(x: x0, y: y0 + u))
        p.closeSubpath()
        return p
    }
}

private struct PixelBubble: View {
    let text: String

    var body: some View {
        ZStack {
            PixelBubbleShape()
                .fill(Color.white)
            PixelBubbleShape()
                .stroke(
                    Palette.ink,
                    style: StrokeStyle(lineWidth: 2, lineCap: .butt, lineJoin: .miter)
                )
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.leading, 8)
                .padding(.trailing, 14)
                .padding(.vertical, 4)
        }
    }
}

// MARK: - Native input field (placeholder is drawn by AppKit so IME preedit
// never overlaps it; focus is reported back to SwiftUI for the pink border)

private struct InputTextField: NSViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let placeholder: String
    let onSubmit: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = NSFont.systemFont(ofSize: 12)
        field.textColor = .white
        field.lineBreakMode = .byTruncatingTail
        field.delegate = context.coordinator
        field.target = context.coordinator
        field.action = #selector(Coordinator.submit(_:))
        context.coordinator.applyPlaceholder(focused, to: field)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        if !focused && field.stringValue != text {
            field.stringValue = text
        }
        if context.coordinator.lastFocused != focused {
            context.coordinator.applyPlaceholder(focused, to: field)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: InputTextField
        var lastFocused: Bool?

        init(_ parent: InputTextField) { self.parent = parent }

        func applyPlaceholder(_ focused: Bool, to field: NSTextField) {
            lastFocused = focused
            let alpha: CGFloat = focused ? 0.4 : 0.55
            field.placeholderAttributedString = NSAttributedString(
                string: parent.placeholder,
                attributes: [
                    .foregroundColor: NSColor.white.withAlphaComponent(alpha),
                    .font: NSFont.systemFont(ofSize: 12)
                ]
            )
        }

        func controlTextDidChange(_ note: Notification) {
            guard let field = note.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        func controlTextDidBeginEditing(_ note: Notification) {
            parent.focused = true
        }

        func controlTextDidEndEditing(_ note: Notification) {
            parent.focused = false
        }

        @objc func submit(_ field: NSTextField) {
            parent.onSubmit()
            field.stringValue = ""
            field.window?.makeFirstResponder(nil)
        }
    }
}

// MARK: - Main UI

struct ContentView: View {
    @ObservedObject var store: CalendarStore
    let onClose: () -> Void
    @State private var newTitle = ""
    @State private var newDate = Date()
    @State private var editing: TodoItem?
    @State private var editTitle = ""
    @State private var celebrating = false
    @State private var feedbackLine = "喵～"
    @State private var showDatePicker = false
    @State private var inputFocused = false

    private var todayItems: [TodoItem] {
        store.todos.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var earlierItems: [TodoItem] {
        store.todos.filter { !Calendar.current.isDateInToday($0.date) }
    }

    private var catMood: PixelCat.Mood {
        if celebrating { return .celebrating }
        if store.todos.isEmpty { return .sleepy }
        if store.todos.allSatisfy({ $0.isDone }) { return .happy }
        return .focused
    }

    private func showFeedback(_ line: String) {
        feedbackLine = line
        withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) {
            celebrating = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation(.easeOut(duration: 0.25)) {
                celebrating = false
            }
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            header
            calendarButton
            listTitle
            listArea
            bottomBar
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .frame(width: 360, height: 520)
        .background(Palette.bg, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.13), radius: 14, y: 6)
        .padding(6)
        .frame(width: 372, height: 532)
        .sheet(item: $editing) { item in
            editSheet(item)
        }
        .onAppear { store.setup() }
        .onChange(of: store.celebrationToken) { _ in
            showFeedback([
                "喵！又完成一件",
                "做得好，摸摸头～",
                "太棒啦，继续！",
                "小猫为你开心"
            ].randomElement() ?? "喵！又完成一件")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { onClose() }
                Text(dateString)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 2)
            HStack(spacing: 0) {
                PixelBubble(text: bubbleText)
                    .frame(width: 140, height: 56)
                    .padding(.trailing, 6)
                ZStack {
                    PixelCat(mood: catMood)
                        .scaleEffect(celebrating ? 1.16 : 1.0)
                        .offset(y: celebrating ? -2 : 0)
                    if celebrating {
                        Text("♥")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.pink)
                            .offset(x: -34, y: 2)
                        Text("♥")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Palette.pink)
                            .offset(x: 34, y: 12)
                    }
                }
                .frame(width: 74, height: 64)
                .contentShape(Rectangle())
                .onTapGesture {
                    showFeedback([
                        "喵呜～",
                        "摸摸头～",
                        "我在呢！",
                        "摇尾巴中…",
                        "喵！"
                    ].randomElement() ?? "喵呜～")
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private var calendarButton: some View {
        Button {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                Text("打开苹果日历")
                Spacer()
                Circle().fill(statusColor).frame(width: 6, height: 6)
                Text(store.status)
                    .font(.system(size: 9))
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineLimit(1)
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: 34)
        }
        .buttonStyle(.plain)
        .background(Palette.ink, in: Capsule())
    }

    private var listTitle: some View {
        HStack(spacing: 6) {
            Text("Today's todos")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Palette.ink)
            Text("\(todayItems.count)")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Palette.pink, in: Capsule())
            Spacer()
        }
        .padding(.top, 2)
    }

    private var listArea: some View {
        ScrollView(.vertical) {
            VStack(spacing: 7) {
                if store.needsPermission {
                    permissionView
                } else if todayItems.isEmpty && earlierItems.isEmpty {
                    emptyView
                }
                ForEach(Array(todayItems.enumerated()), id: \.element.id) { index, item in
                    todoRow(item, color: cardColor(index), showDate: false)
                }
                if !earlierItems.isEmpty {
                    Text("之前未完成")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 2)
                    ForEach(Array(earlierItems.enumerated()), id: \.element.id) { index, item in
                        todoRow(item, color: cardColor(index + 1), showDate: true)
                    }
                }
            }
            .padding(.bottom, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var permissionView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("需要日历权限")
                .font(.system(size: 12, weight: .bold))
            Text("去「系统设置 → 隐私与安全性 → 日历」打开 WorkBuddy 待办，然后点下面的按钮。")
                .font(.system(size: 10))
                .foregroundStyle(Palette.muted)
            Button("重新检查") { store.retryAccess() }
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.rose, in: RoundedRectangle(cornerRadius: 16))
    }

    private var emptyView: some View {
        Text("空白的一天，也不错")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Palette.muted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
    }

    private func todoRow(_ item: TodoItem, color: Color, showDate: Bool) -> some View {
        HStack(spacing: 9) {
            Button { store.toggle(item) } label: {
                ZStack {
                    Circle()
                        .stroke(item.isDone ? Palette.ink : Palette.muted, lineWidth: 1.6)
                        .frame(width: 19, height: 19)
                    if item.isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.ink)
                    }
                }
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(width: 28, height: 28)
            .contentShape(Rectangle())

            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.system(size: 12, weight: .semibold))
                    .strikethrough(item.isDone)
                    .foregroundStyle(item.isDone ? Palette.muted : Palette.ink)
                    .lineLimit(2)
                if showDate {
                    Text(dateLabel(item.date))
                        .font(.system(size: 9))
                        .foregroundStyle(Palette.muted)
                }
            }
            Spacer(minLength: 2)

            Menu {
                Button("编辑标题…") {
                    editTitle = item.title
                    editing = item
                }
                Button(item.isDone ? "标为未完成" : "标为完成") { store.toggle(item) }
                Divider()
                Button("删除", role: .destructive) { store.remove(item) }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(color, in: RoundedRectangle(cornerRadius: 16))
        .opacity(item.isDone ? 0.72 : 1)
    }

    private var bottomBar: some View {
        HStack(spacing: 8) {
            InputTextField(
                text: $newTitle,
                focused: $inputFocused,
                placeholder: "添加今天的待办…",
                onSubmit: addTodo
            )
            .frame(height: 28)
            Button { showDatePicker.toggle() } label: {
                HStack(spacing: 3) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11, weight: .semibold))
                    Text(shortDate(newDate))
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.16), in: Capsule())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showDatePicker, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("选择日期")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.ink)
                    DatePicker("", selection: $newDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .frame(width: 240)
                    Button("完成") { showDatePicker = false }
                        .buttonStyle(.borderedProminent)
                        .tint(Palette.ink)
                        .frame(maxWidth: .infinity)
                }
                .padding(14)
                .frame(width: 268)
                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 14))
            }
            Button { addTodo() } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 28, height: 28)
                    .background(Palette.pink, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Palette.ink, in: Capsule())
        .overlay {
            if inputFocused {
                Capsule()
                    .stroke(Palette.pink, lineWidth: 2)
            }
        }
        .animation(.easeOut(duration: 0.15), value: inputFocused)
    }

    private func cardColor(_ index: Int) -> Color {
        [Palette.lavender, Palette.sky, Palette.rose, Palette.butter][index % 4]
    }

    private var statusColor: Color {
        if store.needsPermission { return .orange }
        if store.status.hasPrefix("已同步") { return Palette.pink }
        if store.status.contains("失败") || store.status.contains("找不到") { return .red }
        return Color.white.opacity(0.5)
    }

    private var bubbleText: String {
        if celebrating { return feedbackLine }
        return speech
    }

    private var speech: String {
        if store.needsPermission { return "需要日历权限\n才能和你一起同步待办" }
        if store.todos.isEmpty { return "今天还没有安排\n写一条试试？" }
        if store.todos.allSatisfy({ $0.isDone }) { return "今天全部完成！\n给你鼓个掌" }
        return "还有 \(store.todos.filter { !$0.isDone }.count) 件事\n一件一件来"
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: Date())
    }

    private func dateLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    private func addTodo() {
        store.add(title: newTitle, date: newDate)
        newTitle = ""
        newDate = Date()
        inputFocused = false
    }

    @ViewBuilder
    private func editSheet(_ item: TodoItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("编辑待办")
                .font(.system(size: 14, weight: .bold))
            TextField("标题", text: $editTitle)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12))
            HStack {
                Spacer()
                Button("取消") { editing = nil }
                    .keyboardShortcut(.cancelAction)
                Button("保存") {
                    store.rename(item, to: editTitle)
                    editing = nil
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.ink)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 300)
    }
}

// MARK: - App / panel

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    // 点击输入框以外的区域时让文本框放弃第一响应者，
    // SwiftUI 的 @FocusState 会同步清除，激活态描边随之消失。
    override func mouseDown(with event: NSEvent) {
        let windowPoint = event.locationInWindow
        if let field = firstResponder as? NSView {
            let fieldFrame = field.convert(field.bounds, to: nil)
            if !fieldFrame.contains(windowPoint) {
                makeFirstResponder(nil)
            }
        }
        super.mouseDown(with: event)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: FloatingPanel?
    private let store = CalendarStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildPanel()
        showPanel()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let title = components.queryItems?.first(where: { $0.name == "title" })?.value
            else { continue }
            store.add(title: title, date: Date())
        }
        showPanel()
    }

    private func buildPanel() {
        let width: CGFloat = 372
        let height: CGFloat = 532
        let screenFrame = NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1200, height: 800)
        let origin = NSPoint(
            x: screenFrame.maxX - width - 24,
            y: screenFrame.maxY - height - 24
        )

        let panel = FloatingPanel(
            contentRect: NSRect(origin: origin, size: NSSize(width: width, height: height)),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false

        let hosting = NSHostingView(rootView: ContentView(store: store) { [weak self] in
            self?.hidePanel()
        })
        hosting.appearance = NSAppearance(named: .aqua)
        panel.contentView = hosting
        self.panel = panel
    }

    func hidePanel() {
        panel?.orderOut(nil)
    }

    func togglePanel() {
        guard let panel else { return }
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        NSApp.activate(ignoringOtherApps: true)
        panel?.orderFrontRegardless()
        panel?.makeKeyAndOrderFront(nil)
    }
}

@main
struct WorkBuddyTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            Button("显示 / 隐藏挂件") { appDelegate.togglePanel() }
            Divider()
            Button("打开苹果日历") {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
            }
            Divider()
            Button("退出") { NSApp.terminate(nil) }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "cat.fill")
                Text("待办")
                    .font(.system(size: 12, weight: .semibold))
            }
        }
    }
}
