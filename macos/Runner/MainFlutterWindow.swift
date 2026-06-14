import Cocoa
import CoreGraphics
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var savedStyleMask: NSWindow.StyleMask = []
  private var savedLevel: NSWindow.Level = .normal
  private var keyMonitor: Any?
  private var globalKeyMonitor: Any?
  private var blackoutChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.setFrame(NSRect(x: 0, y: 0, width: 800, height: 600), display: true)

    self.isOpaque = false
    self.backgroundColor = NSColor.clear

    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)

    savedStyleMask = self.styleMask
    savedLevel = self.level

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "screen_off/blackout",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    blackoutChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(nil); return }
      switch call.method {
      case "on":
        self.turnOn()
        result(nil)
      case "off":
        self.turnOff(notify: false)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }

  private func turnOn() {
    guard let screen = NSScreen.main else { return }
    self.styleMask = [.borderless, .fullSizeContentView]
    self.level = .screenSaver
    self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    self.hasShadow = false
    self.isOpaque = true
    self.backgroundColor = NSColor.black
    self.setFrame(screen.frame, display: true)
    self.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    CGDisplayHideCursor(CGMainDisplayID())
    installEscMonitor()
  }

  private func turnOff(notify: Bool) {
    removeEscMonitor()
    CGDisplayShowCursor(CGMainDisplayID())
    self.orderOut(nil)
    self.level = savedLevel
    self.styleMask = savedStyleMask
    self.hasShadow = true
    self.isOpaque = false
    self.backgroundColor = NSColor.clear
    if notify {
      blackoutChannel?.invokeMethod("didExitBlackout", arguments: nil)
    }
  }

  private func installEscMonitor() {
    if keyMonitor == nil {
      keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
        if event.keyCode == 53 { // Esc
          self?.turnOff(notify: true)
          return nil
        }
        return event
      }
    }
    if globalKeyMonitor == nil {
      globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
        if event.keyCode == 53 {
          self?.turnOff(notify: true)
        }
      }
    }
  }

  private func removeEscMonitor() {
    if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
    if let m = globalKeyMonitor { NSEvent.removeMonitor(m); globalKeyMonitor = nil }
  }
}
