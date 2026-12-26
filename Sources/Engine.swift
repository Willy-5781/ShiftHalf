import AppKit
import Carbon

enum Engine {
    static let sourceID = "com.apple.inputmethod.TCIM.Zhuyin"
    static func isZhuyin() -> Bool {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return false }
        return Unmanaged<CFString>.fromOpaque(ptr).takeUnretainedValue() as String == sourceID
    }

    // ANSI physical positions A through Z in order, including the ISO/JIS variants.
    static let letters: [CGKeyCode] = [
        0,11,8,2,14,3,5,4,34,38,40,37,46,45,31,35,12,15,1,17,32,9,13,7,16,6
    ]
    static let mask = letters.reduce(UInt64(0)) { $0 | (1 << $1) }
    static func matches(_ type: CGEventType, _ key: Int64, _ flags: CGEventFlags) -> Bool {
        // Keep side-specific Shift bits and non-coalesced hardware bits.
        type == .keyDown && key >= 0 && key < 64 && mask & (1 << key) != 0 &&
        (flags.rawValue & 0xffff0000) == CGEventFlags.maskShift.rawValue
    }

    @discardableResult static func apply(_ event: CGEvent, eligible: @autoclosure () -> Bool) -> Bool {
        guard matches(event.type, event.getIntegerValueField(.keyboardEventKeycode), event.flags),
              eligible() else { return false }
        // Only this key-down bears the flag. Never toggle hardware Caps Lock,
        // change the source, post a new key, or replace composition text.
        event.flags.insert(.maskAlphaShift)
        return true
    }
}

enum Policy {
    enum Scope: Equatable { case blocked, textOnly, typing }
    static let typing: Set<String> = [
        "com.apple.TextEdit", "com.apple.Notes", "com.apple.mail", "com.apple.MobileSMS",
        "com.apple.iWork.Pages", "com.apple.iWork.Numbers","com.apple.iWork.Keynote",
        "com.apple.Terminal","com.googlecode.iterm2","com.apple.dt.Xcode","com.microsoft.VSCode",
        "com.microsoft.Word","com.microsoft.Excel","com.microsoft.Powerpoint","com.microsoft.Outlook",
        "com.openai.codex","com.openai.chat","com.google.GeminiMacOS","jp.naver.line.mac",
        "ru.keepcoder.Telegram","org.telegram.desktop","com.tinyspeck.slackmacgap",
        "com.hnc.Discord","md.obsidian","net.whatsapp.WhatsApp","com.apple.Stickies",
        "com.apple.reminders","com.apple.freeform","com.apple.Preview","com.apple.finder",
        "com.sublimetext.4","com.anthropic.claudefordesktop","dev.warp.Warp-Stable"
    ]
    static func excluded(_ id: String, _ path: String, _ category: String) -> Bool {
        let name = (id + " " + path).lowercased()
        return id.isEmpty || category.lowercased().contains("game") ||
            ["steam","wine","playcover","macgacha","riotgames","crossover","hoyoverse","mihoyo",
             "geforcenow","moonlight","remoteplay","battle.net","epicgames","gameporting",
             "parallels","vmware","roblox","minecraft","remoteDesktop".lowercased(),"teamviewer",
             "com.apple.screensharing","com.apple.loginwindow"].contains(where: name.contains)
    }
    static func scope(_ id: String, _ path: String, _ category: String, disabled: Set<String>) -> Scope {
        if disabled.contains(id) || excluded(id, path, category) { return .blocked }
        if typing.contains(id) { return .typing }
        return .textOnly
    }

    static func textFocus(_ pid: pid_t) -> Bool {
        // Only query control metadata. Never fetch a value, key history or selected text.
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.025)
        func attribute(_ el: AXUIElement, _ attr: String) -> CFTypeRef? {
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(el, attr as CFString, &value) == .success else { return nil }
            return value
        }
        guard let el = attribute(app,kAXFocusedUIElementAttribute),
              CFGetTypeID(el) == AXUIElementGetTypeID() else { return false }
        let field = el as! AXUIElement
        AXUIElementSetMessagingTimeout(field, 0.025)
        guard let role = attribute(field, kAXRoleAttribute) as? String,
              ["AXTextField","AXTextArea","AXComboBox","AXSearchField"].contains(role) else { return false }
        return attribute(field,kAXSubroleAttribute) as? String != "AXSecureTextField"
    }
}
