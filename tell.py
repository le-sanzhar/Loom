# Only for the look into a move that stands still: the program writes down each turn of Loom and what it saw in the queue
p = "Devkit/desktop/Sources/LoomDesktop/RunLoopAlarm.swift"; s = open(p, newline="").read().replace("\r\n", "\n")
def r(a, b):
    global s
    assert s.count(a) == 1, a; s = s.replace(a, b)
r("    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n", "    static var depth = 0\n    static func tell(_ text: String) { print(\"\\(text) \\(Int(Date().timeIntervalSince1970 * 1000)) \\(depth)\") }\n\n    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n        depth += 1\n        tell(\"begin\")\n        defer {\n            tell(\"end\")\n            depth -= 1\n        }\n")
r("        guard !keysWait, !dragWaits else { return Date.timeIntervalSinceReferenceDate }\n", "        let keys = keysWait, drag = dragWaits\n        if keys || drag { tell(keys ? \"keys\" : \"drag\") }\n        guard !keys, !drag else { return Date.timeIntervalSinceReferenceDate }\n")
open(p, "w", newline="").write(s)
