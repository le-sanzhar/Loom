# Only for the look into a move that stands still: the program writes down each turn of Loom and what it saw in the queue
p = "Devkit/desktop/Sources/LoomDesktop/RunLoopAlarm.swift"; s = open(p, newline="").read().replace("\r\n", "\n")
def r(a, b):
    global s
    assert s.count(a) == 1, a; s = s.replace(a, b)
r("    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n", "    static var depth = 0\n    static func tell(_ text: String) { print(\"\\(text) \\(Int(Date().timeIntervalSince1970 * 1000)) \\(depth)\") }\n\n    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n        depth += 1\n        tell(\"begin\")\n        defer {\n            tell(\"end\")\n            depth -= 1\n        }\n")
r("        guard !keysWait, !dragWaits else { return Date.timeIntervalSinceReferenceDate }\n", "        let keys = keysWait, drag = dragWaits\n        if keys || drag { tell(keys ? \"keys\" : \"drag\") }\n        guard !keys, !drag else { return Date.timeIntervalSinceReferenceDate }\n")
r(".flatMap { Int($0) } ?? 1", ".flatMap { Int($0) } ?? 2")
r("{ way != 0 && waits(", "{ (way == 2 || way == 4) && waits(")
r("if way == 0 {", "if way == 0 || way == 3 {")
r("        guard !keysWait else { return schedule(Date.timeIntervalSinceReferenceDate, afresh: true) }\n", "        if way == 4 && dragWaits { tell(\"later\") }\n        guard !keysWait, way != 4 || !dragWaits else { return schedule(Date.timeIntervalSinceReferenceDate, afresh: true) }\n")
open(p, "w", newline="").write(s)
# 0: the way of main in a program of Loom. 3: the way of main in the Telegram client, which drains the queue itself
# 4: the run loop still does the work of a turn, a turn does not begin while the request waits. 2: the change, the work of a turn takes no messages
p = "Devkit/desktop/Sources/LoomDesktop/HostProgram.swift"; s = open(p, newline="").read().replace("\r\n", "\n")
r("{ loom_host_run_main_queue() }", "{\n        if RunLoopAlarm.way == 0 || RunLoopAlarm.way == 4 { _ = RunLoop.main.run(mode: .default, before: .distantPast) } else { loom_host_run_main_queue() }\n    }")
open(p, "w", newline="").write(s)
