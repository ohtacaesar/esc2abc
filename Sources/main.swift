import AppKit
import Carbon

// MARK: - 入力ソース

func stringProperty(_ source: TISInputSource, _ key: CFString) -> String? {
    guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
    return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
}

/// 選択できるキーボード入力ソースの一覧。ID を指定すると、そのソースだけに絞る。
func selectableSources(id: String? = nil) -> [TISInputSource] {
    var filter: [CFString: Any] = [
        kTISPropertyInputSourceCategory: kTISCategoryKeyboardInputSource as Any,
        kTISPropertyInputSourceIsSelectCapable: true,
    ]
    if let id { filter[kTISPropertyInputSourceID] = id }
    return TISCreateInputSourceList(filter as CFDictionary, false)?.takeRetainedValue() as? [TISInputSource] ?? []
}

/// 切り替え先。ID の指定がなければ、最後に使った英字入力ソースを使う。
func alphabetSource(id: String?) -> TISInputSource? {
    if let id {
        return selectableSources(id: id).first
    }
    return TISCopyCurrentASCIICapableKeyboardInputSource()?.takeRetainedValue()
}

/// 英字配列で、修飾キーなしでキーを押したときの文字
func baseCharacter(keyCode: UInt16, keyboardType: UInt32) -> String? {
    guard let layout = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
          let pointer = TISGetInputSourceProperty(layout, kTISPropertyUnicodeKeyLayoutData),
          let bytes = CFDataGetBytePtr(Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue())
    else { return nil }

    var deadKeyState: UInt32 = 0
    var length = 0
    var characters = [UniChar](repeating: 0, count: 4)
    let status = bytes.withMemoryRebound(to: UCKeyboardLayout.self, capacity: 1) {
        UCKeyTranslate($0, keyCode, UInt16(kUCKeyActionDown), 0, keyboardType,
                       OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeyState,
                       characters.count, &length, &characters)
    }
    guard status == noErr, length > 0 else { return nil }
    return String(utf16CodeUnits: characters, count: length)
}

// MARK: - キー監視

final class KeyMonitor {
    private let sourceID: String?
    private var tap: CFMachPort?

    init(sourceID: String?) {
        self.sourceID = sourceID
    }

    /// 監視を始める。キー入力は読むだけで、書き換えも遅延もさせない (listenOnly)。
    func start() -> Bool {
        let callback: CGEventTapCallBack = { _, type, event, context in
            if let context {
                Unmanaged<KeyMonitor>.fromOpaque(context).takeUnretainedValue()
                    .handle(type: type, event: event)
            }
            return Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
            eventsOfInterest: CGEventMask(1) << CGEventType.keyDown.rawValue,
            callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }

        self.tap = tap
        let runLoopSource = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private func handle(type: CGEventType, event: CGEvent) {
        // スリープ復帰時などに macOS が監視を止めることがあるので、再開する
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        guard type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 else { return }

        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let keyboardType = UInt32(event.getIntegerValueField(.keyboardEventKeyboardType))

        guard isEscapeKey(keyCode: keyCode, flags: event.flags, baseCharacter: {
            baseCharacter(keyCode: keyCode, keyboardType: keyboardType)
        }) else { return }

        guard let source = alphabetSource(id: sourceID) else {
            NSLog("英字入力ソースが見つかりません")
            return
        }
        let status = TISSelectInputSource(source)
        if status != noErr { NSLog("入力ソースを切り替えられません: %d", status) }
    }
}

// MARK: - 起動

/// 少し待ってから終了する。launchd が起動し直すので、次の起動でやり直せる。
func exitForRetry(_ message: String) -> Never {
    NSLog("%@", message)
    sleep(10)
    exit(1)
}

let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.first == "--list" {
    for source in selectableSources() {
        print(stringProperty(source, kTISPropertyInputSourceID) ?? "?",
              stringProperty(source, kTISPropertyLocalizedName) ?? "?", separator: "\t")
    }
    exit(0)
}

if !CGPreflightListenEventAccess() {
    // 許可されれば、次の起動で動き出す
    _ = CGRequestListenEventAccess()
    exitForRetry("「入力監視」の許可を待っています")
}

let monitor = KeyMonitor(sourceID: arguments.first)
guard monitor.start() else { exitForRetry("キー入力の監視を開始できません") }

// 入力ソースの変更通知を受け取るため、AppKit のイベントループで待つ
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
app.run()
