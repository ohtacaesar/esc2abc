import Carbon
import CoreGraphics

/// 通常モードへ戻るキー (Esc / Ctrl+C / Ctrl+[) かどうかを判定する。
/// - Parameter baseCharacter: 英字配列で、修飾キーなしでそのキーを押したときの文字。
///   配列 (US / JIS / Dvorak) で位置が変わるため、キーコードではなく文字で比べる。
func isEscapeKey(keyCode: UInt16, flags: CGEventFlags, baseCharacter: () -> String?) -> Bool {
    // CapsLock や左右の区別など、判定に関係しないビットを落とす
    let modifiers = flags.intersection([.maskControl, .maskCommand, .maskAlternate, .maskShift])
    if Int(keyCode) == kVK_Escape {
        // Cmd+Option+Esc (強制終了) などのシステムショートカットは対象外
        return modifiers.isDisjoint(with: [.maskCommand, .maskAlternate])
    }
    guard modifiers == .maskControl else { return false }
    let character = baseCharacter()
    return character == "c" || character == "["
}
