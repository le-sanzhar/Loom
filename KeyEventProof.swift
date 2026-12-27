import AppKit
import XCTest
@testable import LoomCompiler
@testable import LoomCore
@_spi(LoomTools) @testable import LoomUI

private final class Ear: LoomViewPlugin {
    var heard: [String] = []
    func didRender(_ view: LoomView) {}
    func detach(_ view: LoomView) {}
    func keyDown(_ view: LoomView, event: LoomInputEvent) -> Bool {
        guard let event = event as? NSEvent else { heard.append("not an NSEvent"); return true }
        heard.append("\(event.type.rawValue) code \(event.keyCode) text \((event.characters ?? "").unicodeScalars.map(\.value)) bare \((event.charactersIgnoringModifiers ?? "").unicodeScalars.map(\.value)) flags \(event.modifierFlags.rawValue) window \(event.windowNumber) at \(event.timestamp) repeat \(event.isARepeat) place \(event.locationInWindow)")
        return true
    }
}

final class KeyEventProof: LoomUITestCase {
    func testBothWaysSendTheSameEvent() throws {
        for inWindow in [true, false] {
            let view = try loomView("Text(\"A\")", width: 300, height: 200)
            if inWindow { shown(view) } else { view.updateNow() }
            let ear = Ear()
            view.plugins.append(ear)
            let keys: [(String, UInt16, String, NSEvent.ModifierFlags)] = [("tab", 48, "\t", []), ("shift+tab", 48, "\t", [.shift]), ("return", 36, "\r", []), ("space", 49, " ", []), ("up", 126, "\u{f700}", []), ("down", 125, "\u{f701}", []), ("right", 124, "\u{f703}", [])]
            for (name, code, text, flags) in keys {
                ear.heard = []
                view.keyDown(with: try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: view.window?.windowNumber ?? 0, context: nil, characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: code)))
                XCTAssertTrue(view.automationKey(name))
                XCTAssertEqual(ear.heard.count, 2)
                XCTAssertEqual(ear.heard.first, ear.heard.last, name)
                print("EVENT \(name): \(ear.heard.first == ear.heard.last ? "same" : "DIFFERENT") \(ear.heard)")
            }
        }
    }
}
