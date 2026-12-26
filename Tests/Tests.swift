import Cocoa
import Carbon

@main struct Tests {
    static var checks = 0
    static func expect(_ good:Bool,_ test:String) {
        checks += 1
        if !good { print("FAIL",test); exit(1) }
    }
    static func unit() {
        let reference = [kVK_ANSI_A,kVK_ANSI_B,kVK_ANSI_C,kVK_ANSI_D,kVK_ANSI_E,kVK_ANSI_F,
                         kVK_ANSI_G,kVK_ANSI_H,kVK_ANSI_I,kVK_ANSI_J,kVK_ANSI_K,kVK_ANSI_L,
                         kVK_ANSI_M,kVK_ANSI_N,kVK_ANSI_O,kVK_ANSI_P,kVK_ANSI_Q,kVK_ANSI_R,
                         kVK_ANSI_S,kVK_ANSI_T,kVK_ANSI_U,kVK_ANSI_V,kVK_ANSI_W,kVK_ANSI_X,
                         kVK_ANSI_Y,kVK_ANSI_Z]
        expect(Engine.letters.map(Int.init) == reference, "ANSI")
        for code in -1...255 {
            for flags in 0..<256 {
                for type:CGEventType in [.keyDown,.keyUp,.flagsChanged] {
                    let accepted = reference.contains(code) && flags == 2 && type == .keyDown
                    expect(Engine.matches(type,Int64(code),CGEventFlags(rawValue:UInt64(flags)<<16)) == accepted, "filter \(code) \(flags)")
                }
            }
        }
        for k in Engine.letters {
            for side: UInt64 in [2,4,6] {
                let ev=CGEvent(keyboardEventSource:nil,virtualKey:k,keyDown:true)!
                let original = CGEventFlags(rawValue:CGEventFlags.maskShift.rawValue | 0x100 | side)
                ev.flags=original
                ev.setIntegerValueField(.keyboardEventAutorepeat,value:1)
                expect(!Engine.apply(ev,eligible:false) && ev.flags == original,"ineligible")
                expect(Engine.apply(ev,eligible:true) && ev.flags == original.union(.maskAlphaShift),"shift")
                expect(ev.getIntegerValueField(.keyboardEventKeycode) == k && ev.getIntegerValueField(.keyboardEventAutorepeat)==1,"identity")
            }
        }
        for id in ["io.playcover.PlayCover","com.valvesoftware.steam","com.lo7ted.macgacha",
                   "com.lo7ted.macgacha.shortcut.zzz","com.riotgames.league.teamfighttactics",
                   "org.winehq.wine","com.apple.ScreenSharing",""] {
            expect(Policy.scope(id,"","",disabled:[]) == .blocked,"skip " + id)
        }
        expect(Policy.scope("com.domain.game","","public.app-category.simulation-games",disabled:[]) == .blocked,"game")
        expect(Policy.scope("xyz","/steamapps/common/Test.app","",disabled:[]) == .blocked,"Steam")
        expect(Policy.scope("com.apple.Notes","","",disabled:["com.apple.Notes"]) == .blocked,"user exclusion")
        expect(Policy.scope("com.apple.TextEdit","","",disabled:[]) == .typing,"textedit")
        expect(Policy.scope("com.apple.Safari","","",disabled:[]) == .textOnly,"web")
        expect(Policy.scope("unknown","","",disabled:[]) == .textOnly,"unclassified")
        print("PASS \(checks) filter, flag, identity, repeat and scope checks")
    }
    static let mbp:[UInt16] = [46,11,35]
    static let chinese:[UInt16] = [23,38,44,49,38,35,22]
    static let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    static func main() {
        setbuf(stdout,nil)
        unit()
        if CommandLine.arguments.contains("--unit") { return }
        guard Engine.isZhuyin() else { print("請先切換至 Apple 繁體注音"); exit(2) }
        let app=NSApplication.shared
        let previous=NSWorkspace.shared.frontmostApplication
        let w=NSWindow(contentRect:NSRect(x:0,y:0,width:520,height:84),styleMask:[.titled],backing:.buffered,defer:false)
        w.title = "ShiftHalf · 隔離輸入測試"
        let v=NSTextView(frame:w.contentView!.bounds)
        v.font = NSFont.systemFont(ofSize:20)
        w.contentView=v
        w.center()
        app.setActivationPolicy(.accessory)
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(v)
        app.activate(ignoringOtherApps:true)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5){
            guard w.isKeyWindow && Engine.isZhuyin() else {print("未取得注音測試焦點");exit(2)}
            if CommandLine.arguments.contains("--manual") {
                // A blank field for physical keyboard testing; no events are posted or recorded.
                w.title="注音下按住 Shift 輸入 MBP，再按 Return 檢查（30 秒）"
                var left = 30
                Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
                    left -= 1
                    let good = v.string.trimmingCharacters(in:.newlines) == "MBP" && !v.hasMarkedText()
                    let baseline = v.string == "ＭＢＰ" && !v.hasMarkedText()
                    if good || baseline || left == 0 {
                        t.invalidate()
                        print(good ? "PASS MBP" : baseline ? "原生全形，請檢查授權、暫停狀態及排除清單" : "尚未確認")
                        if app.isActive { previous?.activate() }
                        exit(good ? 0:3)
                    }
                }
                return
            }
            func type(_ codes:[UInt16],_ flags:CGEventFlags=[],_ convert:Bool=true) {
                for k in codes {
                    let e=CGEvent(keyboardEventSource:nil,virtualKey:k,keyDown:true)!
                    e.flags = flags
                    Engine.apply(e,eligible:convert && Engine.isZhuyin())
                    w.sendEvent(NSEvent(cgEvent:e)!)
                }
            }
            func verify(_ expected:String) {
                expect(v.string == expected && !v.hasMarkedText(), "expected " + expected)
                print("PASS",expected)
                v.string=""
            }
            type(mbp,.maskShift,false);type([36]);verify("ＭＢＰ")
            type(mbp,.maskShift);verify("MBP")
            type(Engine.letters,.maskShift);verify(alphabet)
            type(chinese);expect(v.hasMarkedText(),"active composition")
            type(mbp,.maskShift);type([43],.maskShift);type(chinese);type([47],.maskShift);type([36])
            verify("中文MBP，中文。")
            type(mbp,.maskShift);type(chinese);type([36]);verify("MBP中文")
            type([43,47,18,44],.maskShift);type([36]);verify("，。！？")
            expect(Engine.isZhuyin(),"source preserved")
            if app.isActive { previous?.activate() }
            exit(0)
        }
        app.run()
    }
}
