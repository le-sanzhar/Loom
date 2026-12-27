import Foundation
import LoomCompiler
import LoomCore
import LoomDesktop
import LoomNavigation
import LoomUI

// A film without a border: a dark bar crosses the picture once in two seconds and leaves a trail. Each step is one tick of a timer of the run loop and one block of the main queue
setvbuf(stdout, nil, _IONBF, 0)

final class Film: LoomHostView {
    override var mouseDownCanMoveWindow: Bool { true }
    override var isOpaque: Bool { true }
}

let program = try LoomHostProgram([], size: CGSize(width: 900, height: 560))
let main = LoomPresentedWindow(size: program.size)
main.root.backgroundColor = LoomColor(red: 0.16, green: 0.42, blue: 0.75, alpha: 1)
main.origin = CGPoint(x: 40, y: 40)
let page = LoomView(document: try LoomCompiler.compile("Rect().fillWidth().fillHeight()"), context: LoomUIContext(theme: .light, localize: { $0 }), frame: CGRect(x: 20, y: 440, width: 500, height: 80), trust: .app)
main.root.addSubview(page)
let editor = LoomTypesetEditor()
editor.attach(to: page)
editor.setAttributedText(NSAttributedString(string: "", attributes: [.font: LoomFont.systemFont(ofSize: 18), .foregroundColor: LoomColor.black]))
editor.onTextChange = { print("text \(editor.string)") }
main.router.setResponder(with: main, priority: .low, ignoring: LoomWindowRouter.movementKeys) { page }
main.makeFirstResponder(page)
main.makeKeyAndOrderFront(nil)

let size = CGSize(width: 320, height: 180)
let film = LoomPresentedWindow(size: size)
film.origin = CGPoint(x: 120, y: 160)
film.title = "film"
film._canBecomeKey = false
film.isBorderless = true
film.staysOnTop = true
let picture = Film(frame: .zero)
picture.backgroundColor = LoomColor(red: 0.95, green: 0.55, blue: 0.1, alpha: 1)
let trail = LoomHostView(frame: CGRect(x: 0, y: 70, width: 0, height: 40))
trail.backgroundColor = LoomColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
let bar = LoomHostView(frame: CGRect(x: 0, y: 0, width: 12, height: size.height))
bar.backgroundColor = LoomColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
picture.addSubview(trail)
picture.addSubview(bar)
film.fill(with: picture)
film.orderFront(nil)

var step = 0
let timer = Timer(timeInterval: 0.02, repeats: true) { _ in
    DispatchQueue.main.async {
        step += 1
        let x = CGFloat(step % 100) / 100 * (size.width - 12)
        bar.frame = CGRect(x: x, y: 0, width: 12, height: size.height)
        trail.frame = CGRect(x: 0, y: 70, width: x, height: 40)
        print("step \(Int(Date().timeIntervalSince1970 * 1000)) \(step)")
    }
}
RunLoop.main.add(timer, forMode: .common)
exit(try program.run(main, title: "main") ? 0 : 1)
