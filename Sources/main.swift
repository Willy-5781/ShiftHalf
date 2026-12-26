import AppKit
import Carbon
import ServiceManagement
import OSLog

// This field can be used without any cross-app control permission.
final class DemoField: NSTextView {
    override func keyDown(with event: NSEvent) {
        if let copy = event.cgEvent?.copy(), Engine.apply(copy, eligible:Engine.isZhuyin()),
           let converted = NSEvent(cgEvent:copy) {
            super.keyDown(with:converted)
        } else {
            super.keyDown(with:event)
        }
    }
}


final class Agent: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var permissionTimer: Timer?
    private var enabled = UserDefaults.standard.object(forKey: "conversionEnabled") as? Bool ?? true
    private var suspended = false
    private var excluded = Set(UserDefaults.standard.stringArray(forKey: "excluded") ?? [])
    private var scope = Policy.Scope.blocked
    private var target: NSRunningApplication?
    private var state = L10n.text("starting")
    private var trusted = false
    private var demoWindow: NSWindow?
    private var lastStatus = ""
    private let log = Logger(subsystem:"app.shifthalf.ShiftHalf",category:"Activation")
    private var permissionName: String {
        if #available(macOS 27.3, *) { return L10n.text("permission.override") }
        if #available(macOS 27, *) { return L10n.text("permission.control") }
        return L10n.text("permission.accessibility")
    }

    @objc private func demo() {
        if demoWindow == nil {
            let w = NSWindow(contentRect:NSRect(x:0,y:0,width:560,height:220),
                styleMask:[.titled,.closable],backing:.buffered,defer:false)
            w.isReleasedWhenClosed = false
            w.title = L10n.text("demo.title")
            w.center()
            func label(_ text: String, _ y:CGFloat, bold:Bool=false) {
                let l = NSTextField(labelWithString:text)
                l.font = bold ? .boldSystemFont(ofSize:17) : .systemFont(ofSize:13)
                l.textColor = bold ? .labelColor : .secondaryLabelColor
                l.frame = NSRect(x:20,y:y,width:520,height:25)
                w.contentView?.addSubview(l)
            }
            label(L10n.text("demo.heading"),178,bold:true)
            label(L10n.text("demo.instructions"),150)
            label(L10n.text("demo.note"),11)
            let scroll = NSScrollView(frame:NSRect(x:20,y:47,width:520,height:98))
            scroll.borderType = .bezelBorder
            scroll.hasVerticalScroller = true
            let v = DemoField(frame:NSRect(origin:.zero,size:scroll.contentSize))
            v.font = .systemFont(ofSize:21)
            v.isRichText = false
            v.textContainerInset = NSSize(width:8,height:8)
            v.isAutomaticTextReplacementEnabled = false
            v.isAutomaticSpellingCorrectionEnabled = false
            v.isContinuousSpellCheckingEnabled = false
            v.allowsUndo = true
            scroll.documentView = v
            w.contentView?.addSubview(scroll)
            w.initialFirstResponder = v
            demoWindow = w
        }
        NSApp.activate(ignoringOtherApps:true)
        demoWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.menu = NSMenu()
        status.menu?.delegate = self
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification] {
            ws.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(refresh),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
        refresh()
        if CommandLine.arguments.contains("--demo") { demo() }
    }
    func applicationWillTerminate(_ notification: Notification) { detach() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        refresh()
        demo()
        return true
    }
    @objc private func requestAccess() {
        if AXIsProcessTrusted() { refresh(); return }
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        permissionTimer?.invalidate()
        let stop = ProcessInfo.processInfo.systemUptime + 60
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] t in
            if AXIsProcessTrusted() || ProcessInfo.processInfo.systemUptime > stop { t.invalidate(); self?.refresh() }
        }
    }
    @objc private func settings() {
        requestAccess()
        if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
    private func detach() {
        if let t = tap { CGEvent.tapEnable(tap:t,enable:false); CFMachPortInvalidate(t) }
        if let s = source { CFRunLoopRemoveSource(CFRunLoopGetMain(),s,.commonModes) }
        source = nil
        tap = nil
    }
    private func display(_ text: String) {
        state = text
        if lastStatus != text {
            lastStatus = text
            // No application names, events, field data or user input.
            log.notice("State: \(text,privacy:.public)")
        }
        status.button?.title = !enabled || suspended ? "⇧AⅡ" : !trusted ? "⇧A!" : "⇧A"
        status.button?.appearsDisabled = trusted && tap == nil
        status.button?.toolTip = "ShiftHalf · " + text
    }
    @objc private func refresh() {
        detach()
        target = NSWorkspace.shared.frontmostApplication
        trusted = AXIsProcessTrusted()
        guard enabled else { display(L10n.text("disabled")); return }
        guard trusted else { display(L10n.text("waiting", permissionName)); return }
        permissionTimer?.invalidate()
        guard !suspended else { display(L10n.text("suspended")); return }
        guard Engine.isZhuyin() else { display(L10n.text("standby.source")); return }
        guard let app = target, let id = app.bundleIdentifier, app.processIdentifier > 0,
              app.processIdentifier != getpid(), app.isActive else { display(L10n.text("standby")); return }
        let category = app.bundleURL.flatMap {
            Bundle(url: $0)?.infoDictionary?["LSApplicationCategoryType"] as? String
        } ?? ""
        scope = Policy.scope(id,app.bundleURL?.path ?? "",category,disabled:excluded)
        guard scope != .blocked else { display(L10n.text("excluded")); return }
        let cb: CGEventTapCallBack = { _,type,event,ctx in
            guard let ctx else { return Unmanaged.passUnretained(event) }
            let agent = Unmanaged<Agent>.fromOpaque(ctx).takeUnretainedValue()
            if type == .tapDisabledByTimeout {
                if agent.enabled, !agent.suspended, let t = agent.tap { CGEvent.tapEnable(tap:t,enable:true) }
            } else if type == .tapDisabledByUserInput {
                agent.suspended = true
                DispatchQueue.main.async { [weak agent] in agent?.refresh() }
            } else if type == .keyDown {
                Engine.apply(event,eligible:agent.canConvert())
            }
            return Unmanaged.passUnretained(event)
        }
        guard let t = CGEvent.tapCreateForPid(pid:app.processIdentifier,place:.headInsertEventTap,
            options:.defaultTap,eventsOfInterest:1 << CGEventType.keyDown.rawValue,callback:cb,
            userInfo:Unmanaged.passUnretained(self).toOpaque()) else {
                display(CGPreflightPostEventAccess() ? L10n.text("failure.app") : L10n.text("failure.permission")); return
        }
        tap = t
        source = CFMachPortCreateRunLoopSource(nil,t,0)
        CFRunLoopAddSource(CFRunLoopGetMain(),source,.commonModes)
        CGEvent.tapEnable(tap:t,enable:true)
        display(scope == .typing ? L10n.text("active") : L10n.text("active.text"))
    }
    private func canConvert() -> Bool {
        guard enabled, !suspended, let app = target, app.isActive, !IsSecureEventInputEnabled(), Engine.isZhuyin()
            else { return false }
        return scope == .typing || (scope == .textOnly && Policy.textFocus(app.processIdentifier))
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ sel: Selector? = nil) -> NSMenuItem {
            let item = NSMenuItem(title:title, action:sel, keyEquivalent:"")
            item.target = self
            menu.addItem(item)
            return item
        }
        _ = add("ShiftHalf　" + state)
        menu.addItem(.separator())
        _ = add(L10n.text("menu.demo"),#selector(demo))
        _ = add(L10n.text("menu.permission", permissionName),#selector(settings))
        let conversion = add(L10n.text("menu.enabled"), #selector(toggle))
        conversion.state = enabled ? .on : .off
        if suspended && enabled { _ = add(L10n.text("menu.resume"), #selector(resume)) }
        if let app = target, let id = app.bundleIdentifier, let name = app.localizedName {
            let item = add(L10n.text("menu.exclude", name),#selector(toggleApp(_:)))
            item.representedObject = id
            item.state = excluded.contains(id) ? .on : .off
        }
        if !excluded.isEmpty { _ = add(L10n.text("menu.reset"),#selector(resetExclusions)) }
        _ = add(L10n.text("menu.refresh"),#selector(refresh))
        let loginStatus = SMAppService.mainApp.status
        let item = add(L10n.text(loginStatus == .requiresApproval ? "menu.login.approval" : "menu.login"),
                       #selector(login))
        item.state = loginStatus == .enabled ? .on : .off
        menu.addItem(.separator())
        _ = add(L10n.text("menu.quit"),#selector(quit))
    }
    @objc private func toggle() {
        enabled.toggle()
        UserDefaults.standard.set(enabled, forKey: "conversionEnabled")
        suspended = false
        refresh()
    }
    @objc private func resume() {
        suspended = false
        refresh()
    }
    @objc private func toggleApp(_ item:NSMenuItem) {
        guard let id = item.representedObject as? String else {return}
        if !excluded.insert(id).inserted { excluded.remove(id) }
        save()
    }
    @objc private func resetExclusions() { excluded.removeAll(); save() }
    private func save() {
        UserDefaults.standard.set(excluded.sorted(),forKey:"excluded")
        refresh()
    }
    @objc private func login() {
        do {
            let service = SMAppService.mainApp
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try service.register()
            }
        } catch { NSAlert(error:error).runModal() }
    }
    @objc private func quit() { NSApp.terminate(nil) }
}
let application = NSApplication.shared
let delegate = Agent()
application.delegate = delegate
application.run()
