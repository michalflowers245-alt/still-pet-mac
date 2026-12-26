import AppKit

// A saved bottom-centre anchor keeps different aspect ratios aligned.
func constrained(_ size: NSSize, to frame: NSRect, at anchor: NSPoint) -> NSRect {
    let scale = min(1, frame.width / size.width, frame.height / size.height)
    let width = floor(size.width * scale), height = floor(size.height * scale)
    let x = min(max(frame.minX, anchor.x - width / 2), frame.maxX - width)
    let y = min(max(frame.minY, anchor.y), frame.maxY - height)
    return NSRect(x: x.rounded(), y: y.rounded(), width: width, height: height)
}

final class StickerView: NSImageView {
    weak var owner: Companion?
    private var start = NSPoint.zero
    private var origin = NSPoint.zero
    private var moved = false
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { rightMouseDown(with: event); return }
        start = NSEvent.mouseLocation
        origin = window!.frame.origin
        moved = false
    }
    override func mouseDragged(with event: NSEvent) {
        let pt = NSEvent.mouseLocation
        let dx = pt.x - start.x, dy = pt.y - start.y
        guard moved || hypot(dx,dy) >= 3 else { return }
        moved = true
        window?.setFrameOrigin(NSPoint(x:origin.x + dx, y:origin.y + dy))
    }
    override func mouseUp(with event: NSEvent) {
        if moved { owner?.place(); moved = false }
        else if !event.modifierFlags.contains(.control) { owner?.choose(-1) }
    }
    override func rightMouseDown(with event: NSEvent) {
        if let m = owner?.makeMenu() { NSMenu.popUpContextMenu(m, with:event, for:self) }
    }
}

final class Companion: NSObject, NSApplicationDelegate {
    let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:160,height:240),
        styleMask:[.borderless,.nonactivatingPanel], backing:.buffered, defer:false)
    let view = StickerView()
    let prefs = UserDefaults.standard
    var pages: [URL] = []
    var selected = 0
    var height = 250
    var pin = true
    var item: NSStatusItem!
    var name: String { Bundle.main.object(forInfoDictionaryKey:"CFBundleDisplayName") as? String ?? "Still Pet" }
    var anchor: NSPoint { NSPoint(x:panel.frame.midX, y:panel.frame.minY) }
    let sizes = [145,195,250,320,420]
    var testing: Bool { CommandLine.arguments.contains("--check") }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let dir = Bundle.main.resourceURL!.appendingPathComponent("Pages")
        pages = ((try? FileManager.default.contentsOfDirectory(at:dir,includingPropertiesForKeys:nil)) ?? [])
            .filter { ["png","jpg","jpeg"].contains($0.pathExtension.lowercased()) && NSImage(contentsOf:$0)?.isValid == true }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        guard !pages.isEmpty else { fputs("No readable image resources.\n",stderr); exit(1) }
        prefs.register(defaults:["pin":true,"height":250])
        let stored = prefs.integer(forKey:"height")
        height = sizes.contains(stored) ? stored : 250
        pin = prefs.bool(forKey:"pin")
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = pin ? .floating : .normal
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.title = name
        view.imageScaling = .scaleProportionallyUpOrDown
        view.imageAlignment = .alignCenter
        view.owner = self
        view.toolTip = "单击切图 · 拖动定位 · 右键设置"
        panel.contentView = view
        if testing { check(); exit(0) }
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName:"clock.fill",accessibilityDescription:name)
        item.button?.toolTip = name
        var point = home
        if prefs.object(forKey:"x") != nil {
            let saved = NSPoint(x:prefs.double(forKey:"x"),y:prefs.double(forKey:"y"))
            if NSScreen.screens.contains(where:{ $0.frame.contains(saved) }) { point = saved }
        }
        choose(max(0,min(prefs.integer(forKey:"page"),pages.count-1)),at:point)
        show()
    }
    var home: NSPoint {
        let frame = NSScreen.main!.visibleFrame
        return NSPoint(x:frame.maxX-115,y:frame.minY+8)
    }
    func place(_ point:NSPoint? = nil) {
        let target = point ?? anchor
        let screen = NSScreen.screens.first { $0.frame.contains(target) } ?? panel.screen ?? NSScreen.main!
        let sz = view.image!.size
        let h = CGFloat(height)
        let box = constrained(NSSize(width:h*sz.width/sz.height,height:h),to:screen.visibleFrame,at:target)
        panel.setFrame(box, display:true, animate:false)
        panel.invalidateShadow()
        if !testing {
            prefs.set(box.midX,forKey:"x"); prefs.set(box.minY,forKey:"y")
            prefs.set(height,forKey:"height"); prefs.set(selected,forKey:"page")
        }
    }
    func choose(_ index:Int,at point:NSPoint? = nil) {
        selected = index < 0 ? (selected+1)%pages.count : index
        view.image = NSImage(contentsOf:pages[selected])
        place(point)
        refresh()
    }
    func show() {
        panel.orderFrontRegardless()
        refresh()
    }
    func applicationDidChangeScreenParameters(_ notification: Notification) {
        guard view.image != nil else { return }
        place(NSScreen.screens.contains { $0.frame.contains(anchor) } ? anchor : home)
    }
    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows flag:Bool) -> Bool {
        panel.ignoresMouseEvents = false
        show()
        return true
    }
    func refresh() { item?.menu = makeMenu() }
    func makeMenu() -> NSMenu {
        let m = NSMenu()
        m.autoenablesItems = false
        func add(_ label:String,_ tag:Int,_ checked:Bool = false,_ menu:NSMenu? = nil) {
            let row = NSMenuItem(title:label,action:#selector(performAction(_:)),keyEquivalent:"")
            row.tag = tag
            row.target = self
            row.isEnabled = tag != 0
            row.state = checked ? .on:.off
            (menu ?? m).addItem(row)
        }
        add(name,0)
        for (i,page) in pages.enumerated() {
            add(page.deletingPathExtension().lastPathComponent,1000+i,i==selected)
        }
        m.addItem(.separator())
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        let parent = NSMenuItem(title:"大小 · \(height) pt",action:nil,keyEquivalent:"")
        parent.submenu = submenu
        for h in sizes { add("\(h) pt",h,height==h,submenu) }
        m.addItem(parent)
        add("保持置顶",1,pin)
        add("鼠标穿透（从菜单栏时钟恢复）",2,panel.ignoresMouseEvents)
        add("移回右下角",3)
        add(panel.isVisible ? "暂时隐藏" : "显示桌宠",4)
        m.addItem(.separator())
        add("退出",5)
        return m
    }
    @objc func performAction(_ sender:NSMenuItem) {
        switch sender.tag {
        case 1:
            pin.toggle()
            panel.level = pin ? .floating:.normal
            if !testing { prefs.set(pin,forKey:"pin") }
        case 2: panel.ignoresMouseEvents.toggle()
        case 3: place(home); show()
        case 4: if panel.isVisible { panel.orderOut(nil) } else { show() }
        case 5: NSApp.terminate(nil)
        case 1000...: choose(sender.tag-1000); if !testing { show() }
        default: if sizes.contains(sender.tag) { height = sender.tag; place() }
        }
        refresh()
    }
    func check() {
        func act(_ tag:Int) {
            let i = NSMenuItem(); i.tag = tag; performAction(i)
        }
        let screen = NSScreen.main!.visibleFrame
        for i in pages.indices {
            choose(i,at:home)
            precondition(view.image!.isValid && view.image!.size.height>0)
            for h in sizes {
                act(h)
                for point in [home,NSPoint(x:screen.minX,y:screen.maxY-1),NSPoint(x:screen.maxX-1,y:screen.minY)] {
                    place(point)
                    precondition(screen.insetBy(dx:-1,dy:-1).contains(panel.frame))
                }
            }
            precondition(makeMenu().items.contains { $0.tag==1000+i && $0.state == .on })
        }
        choose(-1); precondition(selected==0)
        act(2); precondition(panel.ignoresMouseEvents); act(2)
        let saved = pin
        act(1); precondition(pin != saved); act(1)
        precondition(!panel.isOpaque && !panel.ignoresMouseEvents)
        print("OK: \(pages.count) images, \(sizes.count) sizes, 3 anchors, cycle, menu, pin and click-through")
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let companion = Companion()
app.delegate = companion
app.run()
