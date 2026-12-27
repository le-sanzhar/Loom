@testable import LoomDesktop
@testable import LoomRenderer
import LoomCompiler
import LoomCore
import XCTest

final class AccessTreeTests: DesktopTextTestCase {
    override var size: CGSize { CGSize(width: 400, height: 700) }
    override var holdsClock: Bool { true }

    private func after(_ tabs: Int, _ source: String) throws -> Screen {
        let screen = try open(source)
        for _ in 0..<tabs {
            if screen.editing || !screen.takes("tab", modifiers: 0) { screen.key("tab", modifiers: 0) }
            screen.frame(size, scale: 1, time: 0)
        }
        return screen
    }

    private func pressed(_ tabs: Int, _ row: Int, _ source: String) throws -> String {
        let screen = try after(tabs, source), node = screen.accessNodes()[row], before = screen.runtime.value(of: "on")
        events = []
        screen.perform(node, .press, value: .nan, text: "")
        let told = events + (screen.runtime.value(of: "on") == before ? [] : ["switch"])
        return told.isEmpty ? "nothing" : told.joined(separator: ", ")
    }

    func testTheTreeOfARowWithControls() throws {
        let source = try String(contentsOfFile: XCTUnwrap(ProcessInfo.processInfo.environment["ACCESS_PAGE"]), encoding: .utf8)
        for tabs in 0...7 {
            for (at, node) in try after(tabs, source).accessNodes().enumerated() {
                print("TREE tabs=\(tabs) \(at) \(node.role) label=\"\(node.label)\" value=\"\(node.value)\" on=\(node.on.map(String.init) ?? "nil") focused=\(node.focused) press=\(try pressed(tabs, at, source))")
            }
        }
    }
}
