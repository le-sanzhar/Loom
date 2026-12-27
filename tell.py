# Only for the check: the program writes down each turn of Loom, and LOOM_WAY picks the code of the turn
# 0: main in a program of Loom. 3: main in the Telegram client, which drains the queue itself. 2: the change
D = "Devkit/desktop/Sources/LoomDesktop/"
def edit(p, *pairs):
    s = open(D + p, newline="").read().replace("\r\n", "\n")
    for a, b in pairs:
        assert s.count(a) == 1, a
        s = s.replace(a, b)
    open(D + p, "w", newline="").write(s)
edit("RunLoopAlarm.swift",
     ("    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n", "    static var depth = 0\n    static func tell(_ text: String) { print(\"\\(text) \\(Int(Date().timeIntervalSince1970 * 1000)) \\(depth)\") }\n\n    static func attend(_ work: () -> Void) {\n        #if os(Windows)\n        depth += 1\n        tell(\"begin\")\n        defer {\n            tell(\"end\")\n            depth -= 1\n        }\n"),
     ("    private static var dragWaits: Bool { waits(", "    static let way = ProcessInfo.processInfo.environment[\"LOOM_WAY\"].flatMap { Int($0) } ?? 2\n    private static var dragWaits: Bool { way == 2 && waits("),
     ("        guard !keysWait, !dragWaits else { return Date.timeIntervalSinceReferenceDate }\n", "        let keys = keysWait, drag = dragWaits\n        if keys || drag { tell(keys ? \"keys\" : \"drag\") }\n        guard !keys, !drag else { return Date.timeIntervalSinceReferenceDate }\n"))
edit("HostProgram.swift", ("{ loom_host_run_main_queue() }", "{\n        if RunLoopAlarm.way == 0 { _ = RunLoop.main.run(mode: .default, before: .distantPast) } else { loom_host_run_main_queue() }\n    }"))
