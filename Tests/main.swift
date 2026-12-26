// 実行: swiftc Sources/EscapeKey.swift Tests/main.swift -o /tmp/esc2abc-test && /tmp/esc2abc-test
import Foundation

let cases: [(String, UInt16, Modifiers, String?, Bool)] = [
    ("Esc", 53, [], nil, true),
    ("Shift+Esc", 53, .shift, nil, true),
    ("Cmd+Option+Esc", 53, [.command, .option], nil, false),
    ("Ctrl+C", 8, .control, "c", true),
    ("Ctrl+C (Dvorak)", 34, .control, "c", true),
    ("Ctrl+J (Dvorak、QWERTYのCの位置)", 8, .control, "j", false),
    ("Ctrl+[ (US)", 33, .control, "[", true),
    ("Ctrl+[ (JIS)", 30, .control, "[", true),
    ("Ctrl+@ (JIS、USの[の位置)", 33, .control, "@", false),
    ("C", 8, [], "c", false),
    ("Cmd+C", 8, .command, "c", false),
    ("Ctrl+Shift+C", 8, [.control, .shift], "c", false),
    ("Ctrl+V", 9, .control, "v", false),
    ("文字が不明", 8, .control, nil, false),
]
var failures = 0
for (name, keyCode, modifiers, character, expected) in cases
where isEscapeKey(keyCode: keyCode, modifiers: modifiers, baseCharacter: { character }) != expected {
    print("NG: \(name)")
    failures += 1
}
print("\(cases.count - failures)/\(cases.count) 成功")
exit(failures == 0 ? 0 : 1)
