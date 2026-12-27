# edges.py <program> <before|change|pc>: the mouse carries the film window of a real Loom program to the edges of the screen and drops it there; then the window with a title
import ctypes, os, subprocess, sys, time
from ctypes import wintypes as w
u = ctypes.WinDLL("user32", use_last_error=True); u.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))
u.FindWindowW.argtypes, u.FindWindowW.restype = [w.LPCWSTR, w.LPCWSTR], w.HWND
u.SetWindowPos.argtypes = [w.HWND, w.HWND] + [ctypes.c_int] * 4 + [w.UINT]
u.GetWindowLongPtrW.argtypes, u.GetWindowLongPtrW.restype = [w.HWND, ctypes.c_int], ctypes.c_ssize_t
for name in ("ShowWindow", "SetForegroundWindow", "GetWindowRect", "IsZoomed", "IsWindowArranged"): getattr(u, name).argtypes = {"ShowWindow": [w.HWND, ctypes.c_int], "GetWindowRect": [w.HWND, ctypes.POINTER(w.RECT)]}.get(name, [w.HWND])
W, H = u.GetSystemMetrics(0), u.GetSystemMetrics(1); area = w.RECT(); u.SystemParametersInfoW(0x30, 0, ctypes.byref(area), 0)
def setting(get):
    value = w.BOOL(); u.SystemParametersInfoW(get, 0, ctypes.byref(value), 0); return value.value
def say(line):
    print("SUM", line, flush=True)
    with open(os.environ.get("GITHUB_STEP_SUMMARY", os.devnull), "a", encoding="utf-8") as out: print("-", line, file=out)
side, bad = sys.argv[2], []
for put in (0x83, 0x91, 0x8F, 0x25): u.SystemParametersInfoW(put, 1, None, 0)
say(f"**{side}**: screen {W}x{H}, work area {area.right - area.left}x{area.bottom - area.top}, arranging {setting(0x82)}, by the mouse {setting(0x90)}")
def rect(window):
    r = w.RECT(); u.GetWindowRect(window, ctypes.byref(r)); return r.left, r.top, r.right - r.left, r.bottom - r.top
def drag(x0, y0, x1, y1):
    u.SetCursorPos(x0, y0); time.sleep(.4); u.mouse_event(2, 0, 0, 0, 0); time.sleep(.2)
    for i in range(1, 41): u.mouse_event(0x8001, round((x0 + (x1 - x0) * i / 40) * 65535 / (W - 1)), round((y0 + (y1 - y0) * i / 40) * 65535 / (H - 1)), 0, 0); time.sleep(.02)
    time.sleep(.8); u.mouse_event(4, 0, 0, 0, 0); time.sleep(1.2)
def back(window, place):
    u.ShowWindow(window, 9); u.SetWindowPos(window, None, *place, 0x14); time.sleep(.6)
app = subprocess.Popen([sys.argv[1]], stdout=open("program.txt", "w"), stderr=subprocess.STDOUT); time.sleep(10)
try:
    film, main = u.FindWindowW(None, "film"), u.FindWindowW(None, "main")
    if app.poll() is not None or not film or not main: raise SystemExit(f"the windows did not open, exit {app.poll()}: " + open("program.txt").read()[-1500:])
    for name, window in ("film", film), ("main", main):
        style = u.GetWindowLongPtrW(window, -16); say(f"{side}, {name}: maximize box {bool(style & 0x10000)}, sizing border {bool(style & 0x40000)}, {rect(window)}")
    changed = {}
    def carry(name, window, home, grab, places):
        for place, (x, y) in places.items():
            back(window, home); start = rect(window); drag(start[0] + grab[0](start), start[1] + grab[1](start), x, y); end = rect(window)
            how = "maximized" if u.IsZoomed(window) else "arranged" if u.IsWindowArranged(window) else "free"
            changed[name, place] = start[2:] != end[2:] or how != "free"
            say(f"{side}, {name} dropped at the {place}: {start} -> {end}, {how}, {'ANOTHER size' if start[2:] != end[2:] else 'its own size'}{', DID NOT MOVE' if start == end else ''}")
            if start == end: bad.append(f"the mouse did not move {name} to the {place}")
    middle = {"middle": (W // 2, H // 2)}; edges = {"left": (0, H // 2), "right": (W - 1, H // 2), "top": (W // 2, 0), "top left": (0, 0), "top right": (W - 1, 0), "bottom left": (0, H - 1), "bottom right": (W - 1, H - 1)}
    centre = (lambda r: r[2] // 2, lambda r: r[3] // 2); home = rect(film)
    carry("film", film, home, centre, {**middle, **edges})
    grown = None
    for inset in (2, 5, 9, 12):
        back(film, home); start = rect(film); x, y = start[0] + start[2] - inset, start[1] + start[3] - inset; drag(x, y, x + 100, y + 60); end = rect(film)
        if end[0] == start[0] and end[2] > start[2] + 50: grown = (start[2:], end[2:], inset); break
    say(f"{side}, film pulled by its corner: {grown}")
    back(film, home); home = rect(main); carry("main", main, (home[0], home[1], 600, 420), (lambda r: 350, lambda r: 14), {"left": edges["left"], "right": edges["right"], "top": edges["top"]})
finally: app.kill()
snapped = sorted(place for (name, place), other in changed.items() if name == "film" and other)
usual = sorted(place for (name, place), other in changed.items() if name == "main" and other)
say(f"**{side}**: the film took another size at {snapped or 'no edge'}; the window with a title at {usual or 'no edge'}")
if len(usual) != 3: bad.append("the window with a title is not arranged at all three edges, so this server may prove nothing")
if not grown: bad.append("the corner does not change the size of the film")
if side == "before" and not snapped: bad.append("the trouble is not seen on this server")
if side != "before" and snapped: bad.append("the film still takes another size")
for line in bad: say(f"**BAD** {line}")
sys.exit(bool(bad))
