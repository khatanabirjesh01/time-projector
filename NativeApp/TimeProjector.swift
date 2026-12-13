import Cocoa

@main
struct TimeProjectorMain {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

final class GoalRepository {
    private(set) var goals: [Goal] = []

    init() {
        if let data = SharedConfig.defaults.data(forKey: SharedConfig.goalsKey),
           let saved = try? JSONDecoder().decode([Goal].self, from: data), !saved.isEmpty {
            goals = saved
        } else {
            goals = [.preview]
        }
    }

    func save(_ goal: Goal) {
        if let index = goals.firstIndex(where: { $0.id == goal.id }) { goals[index] = goal }
        else { goals.insert(goal, at: 0) }
        persist()
    }

    func remove(_ goal: Goal) {
        goals.removeAll { $0.id == goal.id }
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(goals) else { return }
        SharedConfig.defaults.set(data, forKey: SharedConfig.goalsKey)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let repository = GoalRepository()
    private var dashboard: DashboardViewController!
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        dashboard = DashboardViewController(repository: repository, onChange: { [weak self] in self?.updateMenuBar() })
        let window = NSWindow(contentViewController: dashboard)
        window.title = "Time Projector"
        window.setContentSize(NSSize(width: 1_100, height: 720))
        window.minSize = NSSize(width: 760, height: 560)
        window.center()
        window.makeKeyAndOrderFront(nil)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        updateMenuBar()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    @objc private func showApp() {
        NSApp.activate(ignoringOtherApps: true)
        dashboard.view.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func newGoal() { dashboard.presentEditor(for: nil) }
    @objc private func quit() { NSApp.terminate(nil) }

    private func updateMenuBar() {
        guard let goal = repository.goals.first else { return }
        let snapshot = goal.progress()
        statusItem.button?.title = "◌ \(snapshot.percent)%"
        let menu = NSMenu()
        menu.addItem(withTitle: goal.title, action: #selector(showApp), keyEquivalent: "")
        menu.addItem(withTitle: snapshot.primaryText(), action: #selector(showApp), keyEquivalent: "")
        menu.addItem(.separator())
        let today = GeneralTimeScope.today.progress()
        menu.addItem(withTitle: "Today: \(today.percent)% passed", action: #selector(showApp), keyEquivalent: "")
        menu.addItem(withTitle: "New timer…", action: #selector(newGoal), keyEquivalent: "n")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Time Projector", action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        statusItem.menu = menu
    }
}

final class DashboardViewController: NSViewController {
    private let repository: GoalRepository
    private let onChange: () -> Void
    private var goal: Goal
    private var editor: GoalEditorController?
    private var refreshTimer: Timer?

    private let titleLabel = NSTextField(labelWithString: "")
    private let metricLabel = NSTextField(labelWithString: "")
    private let detailLabel = NSTextField(labelWithString: "")
    private let counter = NSSegmentedControl(labels: ["Passed", "Remaining"], trackingMode: .selectOne, target: nil, action: nil)
    private let visualPicker = NSPopUpButton()
    private let canvas = ProjectorCanvas()
    private let stats = NSStackView()
    private let general = GeneralProgressCanvas()

    init(repository: GoalRepository, onChange: @escaping () -> Void) {
        self.repository = repository
        self.onChange = onChange
        self.goal = repository.goals.first ?? .preview
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadView() {
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        view = root

        titleLabel.font = .systemFont(ofSize: 31, weight: .bold)
        metricLabel.font = .monospacedDigitSystemFont(ofSize: 22, weight: .semibold)
        detailLabel.font = .systemFont(ofSize: 13)
        detailLabel.textColor = .secondaryLabelColor

        counter.target = self
        counter.action = #selector(counterChanged)
        counter.segmentStyle = .rounded
        visualPicker.addItems(withTitles: VisualStyle.allCases.map(\.title))
        visualPicker.target = self
        visualPicker.action = #selector(styleChanged)

        let edit = makeButton("Edit", target: self, action: #selector(editGoal))
        let add = makeButton("New timer", target: self, action: #selector(newGoal))
        let top = NSStackView(views: [titleLabel, NSView(), add, edit])
        top.orientation = .horizontal
        top.alignment = .centerY
        top.spacing = 10
        top.arrangedSubviews[1].setContentHuggingPriority(.defaultLow, for: .horizontal)

        let selector = NSStackView(views: [counter, visualPicker, NSView()])
        selector.orientation = .horizontal
        selector.spacing = 10
        selector.arrangedSubviews.last?.setContentHuggingPriority(.defaultLow, for: .horizontal)

        canvas.wantsLayer = true
        canvas.layer?.cornerRadius = 20
        canvas.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        canvas.heightAnchor.constraint(equalToConstant: 255).isActive = true

        stats.orientation = .horizontal
        stats.distribution = .fillEqually
        stats.spacing = 12
        general.heightAnchor.constraint(equalToConstant: 105).isActive = true

        let rhythmTitle = NSTextField(labelWithString: "The rhythm around you")
        rhythmTitle.font = .systemFont(ofSize: 20, weight: .bold)
        let rhythmHint = NSTextField(labelWithString: "Today, this week, and this year at a glance.")
        rhythmHint.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [top, metricLabel, detailLabel, selector, canvas, stats, rhythmTitle, rhythmHint, general])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 30),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -30),
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: root.bottomAnchor, constant: -28),
            top.widthAnchor.constraint(equalTo: stack.widthAnchor),
            selector.widthAnchor.constraint(equalTo: stack.widthAnchor),
            canvas.widthAnchor.constraint(equalTo: stack.widthAnchor),
            stats.widthAnchor.constraint(equalTo: stack.widthAnchor),
            general.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        refresh()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        refreshTimer = Timer.scheduledTimer(timeInterval: 60, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        RunLoop.main.add(refreshTimer!, forMode: .common)
    }
    override func viewWillDisappear() { refreshTimer?.invalidate(); refreshTimer = nil; super.viewWillDisappear() }

    @objc private func refresh() {
        let snapshot = goal.progress()
        titleLabel.stringValue = goal.title
        metricLabel.stringValue = "\(snapshot.percent)% \(goal.direction.shortTitle)  ·  \(snapshot.primaryText())"
        detailLabel.stringValue = "From \(goal.startsAt.formatted(date: .abbreviated, time: .shortened)) to \(goal.deadline.formatted(date: .abbreviated, time: .shortened))"
        counter.selectedSegment = goal.direction == .passed ? 0 : 1
        visualPicker.selectItem(at: VisualStyle.allCases.firstIndex(of: goal.style) ?? 0)
        canvas.goal = goal
        general.needsDisplay = true
        rebuildStats(snapshot)
    }

    private func rebuildStats(_ snapshot: ProgressSnapshot) {
        stats.arrangedSubviews.forEach { stats.removeArrangedSubview($0); $0.removeFromSuperview() }
        let entries = [
            (goal.direction == .passed ? "COMPLETED" : "REMAINING", "\(snapshot.percent)%"),
            ("STARTS", goal.startsAt.formatted(date: .abbreviated, time: .omitted)),
            ("DEADLINE", goal.deadline.formatted(date: .abbreviated, time: .omitted)),
            ("GRANULARITY", goal.granularity.title)
        ]
        for (caption, value) in entries { stats.addArrangedSubview(StatView(caption: caption, value: value)) }
    }

    @objc private func counterChanged() {
        goal.direction = counter.selectedSegment == 0 ? .passed : .remaining
        repository.save(goal); onChange(); refresh()
    }
    @objc private func styleChanged() {
        goal.style = VisualStyle.allCases[visualPicker.indexOfSelectedItem]
        repository.save(goal); onChange(); refresh()
    }
    @objc private func editGoal() { presentEditor(for: goal) }
    @objc private func newGoal() { presentEditor(for: nil) }

    func presentEditor(for editing: Goal?) {
        let controller = GoalEditorController(goal: editing) { [weak self] saved in
            guard let self else { return }
            self.repository.save(saved); self.goal = saved; self.onChange(); self.refresh()
        }
        editor = controller
        view.window?.beginSheet(controller.window!, completionHandler: { [weak self] _ in self?.editor = nil })
    }
}

private final class StatView: NSView {
    init(caption: String, value: String) {
        super.init(frame: .zero)
        let top = NSTextField(labelWithString: caption)
        top.font = .systemFont(ofSize: 10, weight: .bold); top.textColor = .secondaryLabelColor
        let bottom = NSTextField(labelWithString: value)
        bottom.font = .systemFont(ofSize: 14, weight: .medium); bottom.lineBreakMode = .byTruncatingTail
        let stack = NSStackView(views: [top, bottom]); stack.orientation = .vertical; stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false; addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: leadingAnchor), stack.trailingAnchor.constraint(equalTo: trailingAnchor), stack.topAnchor.constraint(equalTo: topAnchor), stack.bottomAnchor.constraint(equalTo: bottomAnchor)])
    }
    required init?(coder: NSCoder) { fatalError() }
}

private func makeButton(_ title: String, target: AnyObject, action: Selector) -> NSButton {
    let button = NSButton(title: title, target: target, action: action)
    button.bezelStyle = .rounded
    return button
}

private final class ProjectorCanvas: NSView {
    var goal: Goal = .preview { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let rect = bounds.insetBy(dx: 28, dy: 28)
        let snapshot = goal.progress()
        let fraction = CGFloat(snapshot.displayFraction)
        let color = goal.accent.nsColor
        switch goal.style {
        case .dots: drawDots(in: rect, fraction: fraction, color: color, blocks: false)
        case .blocks: drawDots(in: rect, fraction: fraction, color: color, blocks: true)
        case .line: drawLine(in: rect, fraction: fraction, color: color)
        case .dial: drawDial(in: rect, fraction: fraction, color: color)
        case .horizon: drawHorizon(in: rect, fraction: fraction, color: color)
        }
    }

    private func drawDots(in rect: NSRect, fraction: CGFloat, color: NSColor, blocks: Bool) {
        let count = max(12, min(180, goal.dotCount))
        let columns = max(6, Int(rect.width / (blocks ? 38 : 24)))
        let rows = Int(ceil(Double(count) / Double(columns)))
        let cellW = rect.width / CGFloat(columns)
        let cellH = rect.height / CGFloat(rows)
        let visible = Int((CGFloat(count) * fraction).rounded(.down))
        for index in 0..<count {
            let row = index / columns, column = index % columns
            let cell = NSRect(x: rect.minX + CGFloat(column) * cellW, y: rect.maxY - CGFloat(row + 1) * cellH, width: cellW, height: cellH).insetBy(dx: blocks ? 4 : 6, dy: blocks ? 4 : 6)
            let fill = index < visible ? color : NSColor.secondaryLabelColor.withAlphaComponent(0.13)
            if blocks {
                NSBezierPath(roundedRect: cell, xRadius: 4, yRadius: 4).apply { fill.setFill(); $0.fill() }
            } else {
                NSBezierPath(ovalIn: cell).apply { fill.setFill(); $0.fill() }
            }
        }
    }

    private func drawLine(in rect: NSRect, fraction: CGFloat, color: NSColor) {
        let bar = NSRect(x: rect.minX, y: rect.midY - 8, width: rect.width, height: 16)
        NSBezierPath(roundedRect: bar, xRadius: 8, yRadius: 8).apply { NSColor.secondaryLabelColor.withAlphaComponent(0.13).setFill(); $0.fill() }
        let filled = NSRect(x: bar.minX, y: bar.minY, width: max(8, bar.width * fraction), height: bar.height)
        NSBezierPath(roundedRect: filled, xRadius: 8, yRadius: 8).apply { color.setFill(); $0.fill() }
        let x = min(bar.maxX - 10, max(bar.minX + 10, bar.minX + bar.width * fraction))
        NSBezierPath(ovalIn: NSRect(x: x - 9, y: bar.midY - 9, width: 18, height: 18)).apply { NSColor.windowBackgroundColor.setFill(); $0.fill(); color.setStroke(); $0.lineWidth = 2; $0.stroke() }
    }

    private func drawDial(in rect: NSRect, fraction: CGFloat, color: NSColor) {
        let size = min(rect.width, rect.height)
        let circle = NSRect(x: rect.midX - size / 2, y: rect.midY - size / 2, width: size, height: size).insetBy(dx: 18, dy: 18)
        NSBezierPath(ovalIn: circle).apply { NSColor.secondaryLabelColor.withAlphaComponent(0.13).setStroke(); $0.lineWidth = 14; $0.stroke() }
        let arc = NSBezierPath()
        arc.appendArc(withCenter: NSPoint(x: circle.midX, y: circle.midY), radius: circle.width / 2, startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
        color.setStroke(); arc.lineWidth = 14; arc.lineCapStyle = .round; arc.stroke()
        let paragraph = NSMutableParagraphStyle(); paragraph.alignment = .center
        let text = "\(Int((fraction * 100).rounded()))%" as NSString
        text.draw(in: NSRect(x: circle.minX, y: circle.midY - 16, width: circle.width, height: 32), withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 28, weight: .bold), .foregroundColor: NSColor.labelColor, .paragraphStyle: paragraph])
    }

    private func drawHorizon(in rect: NSRect, fraction: CGFloat, color: NSColor) {
        let y = rect.midY
        NSBezierPath().apply { $0.move(to: NSPoint(x: rect.minX, y: y)); $0.line(to: NSPoint(x: rect.maxX, y: y)); NSColor.secondaryLabelColor.withAlphaComponent(0.22).setStroke(); $0.lineWidth = 2; $0.stroke() }
        let x = rect.minX + rect.width * fraction
        NSBezierPath().apply { $0.move(to: NSPoint(x: rect.minX, y: y)); $0.line(to: NSPoint(x: x, y: y)); color.setStroke(); $0.lineWidth = 3; $0.stroke() }
        let dot = NSBezierPath(ovalIn: NSRect(x: x - 9, y: y - 9, width: 18, height: 18))
        color.setFill(); dot.fill()
        let text = "NOW" as NSString
        text.draw(at: NSPoint(x: min(rect.maxX - 32, max(rect.minX, x - 14)), y: y + 20), withAttributes: [.font: NSFont.systemFont(ofSize: 10, weight: .bold), .foregroundColor: color])
    }
}

private extension NSBezierPath {
    func apply(_ body: (NSBezierPath) -> Void) { body(self) }
}

private extension Accent {
    var nsColor: NSColor {
        switch self {
        case .violet: return .systemPurple
        case .blue: return .systemBlue
        case .mint: return .systemMint
        case .orange: return .systemOrange
        case .pink: return .systemPink
        }
    }
}

private final class GeneralProgressCanvas: NSView {
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let scopes: [GeneralTimeScope] = [.today, .week, .year]
        let width = bounds.width / 3
        for (index, scope) in scopes.enumerated() {
            let rect = NSRect(x: CGFloat(index) * width + 8, y: 8, width: width - 16, height: bounds.height - 16)
            let snapshot = scope.progress()
            let title = scope.title as NSString
            title.draw(at: NSPoint(x: rect.minX, y: rect.maxY - 18), withAttributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.labelColor])
            let caption = "\(snapshot.percent)% passed" as NSString
            caption.draw(at: NSPoint(x: rect.minX, y: rect.maxY - 38), withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium), .foregroundColor: NSColor.secondaryLabelColor])
            let bar = NSRect(x: rect.minX, y: rect.minY + 12, width: rect.width, height: 8)
            NSBezierPath(roundedRect: bar, xRadius: 4, yRadius: 4).apply { NSColor.secondaryLabelColor.withAlphaComponent(0.14).setFill(); $0.fill() }
            let fill = NSRect(x: bar.minX, y: bar.minY, width: bar.width * CGFloat(snapshot.completedFraction), height: bar.height)
            NSBezierPath(roundedRect: fill, xRadius: 4, yRadius: 4).apply { NSColor.systemBlue.setFill(); $0.fill() }
        }
    }
}

private final class GoalEditorController: NSWindowController {
    private let existing: Goal?
    private let onSave: (Goal) -> Void
    private let titleField = NSTextField(string: "")
    private let startPicker = NSDatePicker()
    private let endPicker = NSDatePicker()
    private let direction = NSSegmentedControl(labels: ["Time passed", "Time remaining"], trackingMode: .selectOne, target: nil, action: nil)
    private let style = NSPopUpButton()
    private let granularity = NSPopUpButton()
    private let accent = NSPopUpButton()
    private let dots = NSStepper()
    private let dotsLabel = NSTextField(labelWithString: "")

    init(goal: Goal?, onSave: @escaping (Goal) -> Void) {
        existing = goal
        self.onSave = onSave
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 510, height: 510), styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = goal == nil ? "New timer" : "Edit timer"
        panel.isReleasedWhenClosed = false
        super.init(window: panel)
        build()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build() {
        let current = existing ?? Goal(title: "My deadline", startsAt: .now, deadline: .now.addingTimeInterval(60 * 60 * 24 * 42), direction: .remaining, granularity: .day, style: .dots, accent: .violet, dotCount: 42)
        titleField.stringValue = current.title
        for picker in [startPicker, endPicker] {
            picker.datePickerStyle = .textFieldAndStepper
            picker.datePickerElements = [.yearMonthDay, .hourMinute]
        }
        startPicker.dateValue = current.startsAt; endPicker.dateValue = current.deadline
        direction.selectedSegment = current.direction == .passed ? 0 : 1
        [style, granularity, accent].forEach { $0.removeAllItems() }
        style.addItems(withTitles: VisualStyle.allCases.map(\.title)); style.selectItem(at: VisualStyle.allCases.firstIndex(of: current.style) ?? 0)
        granularity.addItems(withTitles: TimeGranularity.allCases.map(\.title)); granularity.selectItem(at: TimeGranularity.allCases.firstIndex(of: current.granularity) ?? 0)
        accent.addItems(withTitles: Accent.allCases.map(\.title)); accent.selectItem(at: Accent.allCases.firstIndex(of: current.accent) ?? 0)
        dots.minValue = 12; dots.maxValue = 180; dots.increment = 6; dots.integerValue = current.dotCount; dots.target = self; dots.action = #selector(updateDotsLabel)
        updateDotsLabel()

        let durationButtons = NSStackView(views: [
            makeButton("6 days", target: self, action: #selector(setSixDays)),
            makeButton("6 weeks", target: self, action: #selector(setSixWeeks)),
            makeButton("6 months", target: self, action: #selector(setSixMonths))
        ])
        durationButtons.orientation = .horizontal; durationButtons.spacing = 8
        let form = NSStackView(views: [
            field("Goal name", titleField), field("Starts", startPicker), field("Deadline", endPicker),
            field("Quick duration", durationButtons), field("Counter", direction), field("Visual", style),
            field("Units displayed", dots), field("", dotsLabel), field("Granularity", granularity), field("Accent", accent)
        ])
        form.orientation = .vertical; form.spacing = 10
        let cancel = makeButton("Cancel", target: self, action: #selector(cancel))
        let save = makeButton(existing == nil ? "Create timer" : "Save changes", target: self, action: #selector(save))
        save.keyEquivalent = "\r"
        let controls = NSStackView(views: [cancel, NSView(), save]); controls.orientation = .horizontal; controls.spacing = 10
        controls.arrangedSubviews[1].setContentHuggingPriority(.defaultLow, for: .horizontal)
        let stack = NSStackView(views: [form, NSView(), controls]); stack.orientation = .vertical; stack.spacing = 18; stack.edgeInsets = NSEdgeInsets(top: 24, left: 26, bottom: 24, right: 26); stack.translatesAutoresizingMaskIntoConstraints = false
        window?.contentView = NSView(); window?.contentView?.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: window!.contentView!.leadingAnchor), stack.trailingAnchor.constraint(equalTo: window!.contentView!.trailingAnchor), stack.topAnchor.constraint(equalTo: window!.contentView!.topAnchor), stack.bottomAnchor.constraint(equalTo: window!.contentView!.bottomAnchor)])
    }

    private func field(_ title: String, _ control: NSView) -> NSStackView {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 12, weight: .medium); label.setContentHuggingPriority(.required, for: .horizontal)
        let row = NSStackView(views: [label, control]); row.orientation = .horizontal; row.alignment = .centerY; row.spacing = 12
        label.widthAnchor.constraint(equalToConstant: 110).isActive = true
        return row
    }

    @objc private func updateDotsLabel() { dotsLabel.stringValue = "\(dots.integerValue) dots / blocks" }
    @objc private func setSixDays() { setDuration(.day, 6) }
    @objc private func setSixWeeks() { setDuration(.weekOfYear, 6) }
    @objc private func setSixMonths() { setDuration(.month, 6) }
    private func setDuration(_ component: Calendar.Component, _ amount: Int) {
        endPicker.dateValue = Calendar.current.date(byAdding: component, value: amount, to: startPicker.dateValue) ?? endPicker.dateValue
    }
    @objc private func cancel() { closeSheet() }
    @objc private func save() {
        guard !titleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, endPicker.dateValue > startPicker.dateValue else { NSSound.beep(); return }
        let goal = Goal(id: existing?.id ?? UUID(), title: titleField.stringValue, startsAt: startPicker.dateValue, deadline: endPicker.dateValue,
                        direction: direction.selectedSegment == 0 ? .passed : .remaining,
                        granularity: TimeGranularity.allCases[granularity.indexOfSelectedItem],
                        style: VisualStyle.allCases[style.indexOfSelectedItem], accent: Accent.allCases[accent.indexOfSelectedItem],
                        dotCount: dots.integerValue, createdAt: existing?.createdAt ?? .now)
        onSave(goal); closeSheet()
    }
    private func closeSheet() { window?.sheetParent?.endSheet(window!) }
}
