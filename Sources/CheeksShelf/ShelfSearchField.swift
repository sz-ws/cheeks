// The text field behind type-to-search. It is first responder from the moment the shelf opens, though unseen,
// because an input method can only compose into a real text view that already has the keyboard.
// Commands arrive through doCommandBy, which AppKit calls only after the input method has declined the key,
// so Return, Escape and the arrows belong to the candidate window while text is marked.
import AppKit
import CheeksModel
import SwiftUI

struct ShelfSearchField: NSViewRepresentable {
    let session: ShelfSession

    func makeCoordinator() -> Coordinator { Coordinator(session: session) }

    func makeNSView(context: Context) -> EagerTextField {
        let field = EagerTextField()
        let cell = ComposingCell(textCell: "")
        cell.editor.onCompose = { [weak coordinator = context.coordinator] in coordinator?.textChanged(in: $0) }
        field.cell = cell
        field.isEditable = true
        field.isSelectable = true
        field.delegate = context.coordinator
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 13, weight: .medium)
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.setAccessibilityLabel(tr("搜尋圖示", "Search icons"))
        return field
    }

    func updateNSView(_ field: EagerTextField, context: Context) {
        field.alphaValue = session.isSearching ? 1 : 0
        let isComposing = (field.currentEditor() as? NSTextView)?.hasMarkedText() ?? false
        if !isComposing, session.query.isEmpty, !session.isComposing, !field.stringValue.isEmpty { field.stringValue = "" }
    }

    final class EagerTextField: NSTextField {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.makeFirstResponder(self)
            // Taking focus selects everything, and the next key would replace what was typed.
            currentEditor()?.selectedRange = NSRange(location: stringValue.utf16.count, length: 0)
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        private let session: ShelfSession
        init(session: ShelfSession) { self.session = session }

        func controlTextDidChange(_ notification: Notification) {
            guard let editor = notification.userInfo?["NSFieldEditor"] as? NSTextView else { return }
            textChanged(in: editor)
        }

        func textChanged(in editor: NSTextView) {
            // Filtering on half-typed phonetics would empty the grid between every syllable.
            let marked = editor.hasMarkedText() ? editor.markedRange() : NSRange(location: 0, length: 0)
            let committed = (editor.string as NSString).replacingCharacters(in: marked, with: "")
            session.search(committed, isComposing: editor.hasMarkedText())
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.moveUp): session.move(.up)
            case #selector(NSResponder.moveDown): session.move(.down)
            case #selector(NSResponder.moveLeft): session.move(.left)
            case #selector(NSResponder.moveRight): session.move(.right)
            case #selector(NSResponder.insertNewline): session.activateTarget()
            case #selector(NSResponder.insertTab): session.tab(backward: false)
            case #selector(NSResponder.insertBacktab): session.tab(backward: true)
            case #selector(NSResponder.cancelOperation): session.escape()
            default: return false
            }
            return true
        }
    }
}

/// A text field says nothing while an input method composes, so the search would stay invisible until the first
/// word was committed. This editor reports it.
private final class ComposingEditor: NSTextView {
    var onCompose: (NSTextView) -> Void = { _ in }

    override func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) {
        super.setMarkedText(string, selectedRange: selectedRange, replacementRange: replacementRange)
        onCompose(self)
    }

    override func unmarkText() {
        super.unmarkText()
        onCompose(self)
    }
}

private final class ComposingCell: NSTextFieldCell {
    let editor = ComposingEditor()

    override func fieldEditor(for controlView: NSView) -> NSTextView? {
        editor.isFieldEditor = true
        editor.markedTextAttributes = [.underlineStyle: NSUnderlineStyle.single.rawValue]
        return editor
    }
}
