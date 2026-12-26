/// 通常モードへ戻るキー (Esc / Ctrl+C / Ctrl+[) かどうかを判定する。
struct Modifiers: OptionSet {
    let rawValue: Int
    static let control = Modifiers(rawValue: 1)
    static let command = Modifiers(rawValue: 2)
    static let option = Modifiers(rawValue: 4)
    static let shift = Modifiers(rawValue: 8)
}

private let escKeyCode: UInt16 = 53

/// - Parameter baseCharacter: 英字配列で、修飾キーなしでそのキーを押したときの文字。
///   配列 (US / JIS / Dvorak) で位置が変わるため、キーコードではなく文字で比べる。
func isEscapeKey(keyCode: UInt16, modifiers: Modifiers, baseCharacter: () -> String?) -> Bool {
    if keyCode == escKeyCode {
        // Cmd+Option+Esc (強制終了) などのシステムショートカットは対象外
        return modifiers.isDisjoint(with: [.command, .option])
    }
    guard modifiers == .control else { return false }
    let character = baseCharacter()
    return character == "c" || character == "["
}
