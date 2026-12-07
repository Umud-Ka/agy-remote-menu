import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let daemon = DaemonController()
    private var pollTimer: Timer?
    private var wakeObserver: NSObjectProtocol?

    private var currentState: DaemonState = .stopped
    private var currentAction: DaemonAction?
    private var lastIconState: CowIconState?

    private lazy var menu: NSMenu = {
        let m = NSMenu()
        m.delegate = self
        m.autoenablesItems = false
        return m
    }()

    private lazy var toggleMenuItem: NSMenuItem = {
        let item = NSMenuItem(title: "Start", action: #selector(handleToggleMenuItem), keyEquivalent: "")
        item.target = self
        return item
    }()

    private lazy var quitMenuItem: NSMenuItem = {
        let item = NSMenuItem(title: "Quit", action: #selector(handleQuit), keyEquivalent: "q")
        item.target = self
        return item
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(handleStatusBarClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        menu.addItem(toggleMenuItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(quitMenuItem)

        daemon.onStateChange = { [weak self] state, action in
            self?.updateUI(state: state, action: action)
        }

        updateUI(state: .stopped, action: nil)
        daemon.refreshStatus()

        let timer = Timer.scheduledTimer(withTimeInterval: 12.0, repeats: true) { [weak self] _ in
            self?.daemon.refreshStatus()
        }
        timer.tolerance = 3.0
        pollTimer = timer

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.daemon.refreshStatus()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollTimer?.invalidate()
        if let observer = wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    private func updateUI(state: DaemonState, action: DaemonAction?) {
        currentState = state
        currentAction = action

        let iconState: CowIconState = (action != nil)
            ? .busy
            : ((state == .running) ? .running : .stopped)

        if let button = statusItem.button {
            if lastIconState != iconState {
                button.image = CowIconRenderer.makeMenuBarImage(state: iconState)
                lastIconState = iconState
            }
            switch (state, action) {
            case (_, .starting?):
                button.toolTip = "AGy Remote Control: Starting…"
            case (_, .stopping?):
                button.toolTip = "AGy Remote Control: Stopping…"
            case (.running, nil):
                button.toolTip = "AGy Remote Control: Running (Right-click to stop)"
            case (.stopped, nil):
                button.toolTip = "AGy Remote Control: Stopped (Right-click to start)"
            }
        }

        switch (currentState, currentAction) {
        case (_, .starting?):
            toggleMenuItem.title = "Starting…"
            toggleMenuItem.isEnabled = false
        case (_, .stopping?):
            toggleMenuItem.title = "Stopping…"
            toggleMenuItem.isEnabled = false
        case (.running, nil):
            toggleMenuItem.title = "Stop"
            toggleMenuItem.isEnabled = true
        case (.stopped, nil):
            toggleMenuItem.title = "Start"
            toggleMenuItem.isEnabled = true
        }
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        let isRightClick = (event.type == .rightMouseUp) ||
            (event.type == .leftMouseUp && event.modifierFlags.contains(.control))

        if isRightClick {
            daemon.toggle()
        } else {
            daemon.refreshStatus()
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        statusItem.menu = nil
    }

    @objc private func handleToggleMenuItem() {
        daemon.setRunning(currentState != .running)
    }

    @objc private func handleQuit() {
        NSApp.terminate(nil)
    }
}
