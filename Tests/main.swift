// 実行: swiftc Sources/EscapeKey.swift Tests/main.swift -o /tmp/esc2abc-test && /tmp/esc2abc-test
import CoreGraphics
import Foundation

let cases: [(String, UInt16, CGEventFlags, String?, Bool)] = [
    ("Esc", 53, [], nil, true),
    ("Shift+Esc", 53, .maskShift, nil, true),
    ("Cmd+Option+Esc", 53, [.maskCommand, .maskAlternate], nil, false),
    ("Ctrl+C", 8, .maskControl, "c", true),
    ("Ctrl+C (Dvorak)", 34, .maskControl, "c", true),
    ("Ctrl+J (Dvorak、QWERTYのCの位置)", 8, .maskControl, "j", false),
    ("Ctrl+[ (US)", 33, .maskControl, "[", true),
    ("Ctrl+[ (JIS)", 30, .maskControl, "[", true),
    ("Ctrl+@ (JIS、USの[の位置)", 33, .maskControl, "@", false),
    ("C", 8, [], "c", false),
    ("Cmd+C", 8, .maskCommand, "c", false),
    ("Ctrl+Shift+C", 8, [.maskControl, .maskShift], "c", false),
    ("Ctrl+V", 9, .maskControl, "v", false),
    ("CapsLock+Ctrl+C", 8, [.maskControl, .maskAlphaShift], "c", true),
    ("文字が不明", 8, .maskControl, nil, false),
]
var failures = 0
for (name, keyCode, flags, character, expected) in cases
where isEscapeKey(keyCode: keyCode, flags: flags, baseCharacter: { character }) != expected {
    print("NG: \(name)")
    failures += 1
}
print("\(cases.count - failures)/\(cases.count) 成功")
exit(failures == 0 ? 0 : 1)
