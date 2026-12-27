# linux.py <name of the window manager>: where does it put a small window without a border that the mouse drops at an edge of the screen.
# "today" is the hint that Loom writes (no decorations), "no maximize" also says that the window can't be maximized. "ordinary" has a border.
import os, sys, threading, time
from Xlib import X, Xatom, Xutil, display
from Xlib.ext import xtest
from Xlib.protocol import event
name = sys.argv[1]
def say(line):
    print("SUM", line, flush=True)
    with open(os.environ.get("GITHUB_STEP_SUMMARY", os.devnull), "a", encoding="utf-8") as out: print("-", line, file=out)
d, hand = display.Display(), display.Display()
screen = d.screen(); root = screen.root; W, H = screen.width_in_pixels, screen.height_in_pixels
atom = d.intern_atom
def frame(view, window):
    place = view.create_resource_object("window", window.id); size = place.get_geometry(); at = place.translate_coords(view.screen().root, 0, 0)
    return -at.x, -at.y, size.width, size.height
def state(view, window):
    found = view.create_resource_object("window", window.id).get_full_property(view.intern_atom("_NET_WM_STATE"), Xatom.ATOM)
    return " ".join(view.get_atom_name(one).replace("_NET_WM_STATE_", "") for one in (found.value if found else [])) or "none"
def make(kind):
    window = root.create_window(300, 200, 445, 250, 0, screen.root_depth, background_pixel=screen.white_pixel, event_mask=X.ButtonPressMask | X.StructureNotifyMask)
    window.set_wm_name(kind); window.set_wm_class("film", "film")
    window.set_wm_normal_hints(flags=Xutil.PPosition | Xutil.PSize, x=300, y=200, width=445, height=250)
    # flags, functions, decorations: 2 means "only decorations are told", 3 "functions too"; functions 2 | 4 | 8 | 32 are resize, move, minimize, close
    if kind != "ordinary": window.change_property(atom("_MOTIF_WM_HINTS"), atom("_MOTIF_WM_HINTS"), 32, [2, 0, 0, 0, 0] if kind == "today" else [3, 2 | 4 | 8 | 32, 0, 0, 0])
    window.map(); d.sync(); return window
def drag(place, x, y):
    x0, y0 = place[0] + 60, place[1] + 60
    xtest.fake_input(hand, X.MotionNotify, x=x0, y=y0); hand.sync(); time.sleep(.3); xtest.fake_input(hand, X.ButtonPress, 1); hand.sync(); time.sleep(.3)
    for i in range(1, 41): xtest.fake_input(hand, X.MotionNotify, x=round(x0 + (x - x0) * i / 40), y=round(y0 + (y - y0) * i / 40)); hand.sync(); time.sleep(.02)
    time.sleep(.8); xtest.fake_input(hand, X.ButtonRelease, 1); hand.sync(); time.sleep(1.2)
def home(window):
    ours = hand.create_resource_object("window", window.id); manager = hand.screen().root
    for first in ("_NET_WM_STATE_FULLSCREEN", None):
        data = [0, hand.intern_atom("_NET_WM_STATE_MAXIMIZED_VERT"), hand.intern_atom("_NET_WM_STATE_MAXIMIZED_HORZ"), 1, 0] if first is None else [0, hand.intern_atom(first), 0, 1, 0]
        manager.send_event(event.ClientMessage(window=ours, client_type=hand.intern_atom("_NET_WM_STATE"), data=(32, data)), event_mask=X.SubstructureRedirectMask | X.SubstructureNotifyMask)
    ours.configure(x=300, y=200, width=445, height=250); hand.sync(); time.sleep(.7)
def work(windows):
    try:
        for window, kind in windows:
            hand.create_resource_object("window", window.id).raise_window(); hand.sync(); time.sleep(.3); took = []
            for at, (x, y) in {"middle": (W // 2, H // 2), "left": (0, H // 2), "right": (W - 1, H // 2), "top": (W // 2, 0), "top left": (0, 0), "bottom right": (W - 1, H - 1)}.items():
                home(window); start = frame(hand, window); drag(start, x, y); end = frame(hand, window); other = end[2:] != start[2:]
                if other: took.append(at)
                say(f"{name}, {kind}, dropped at the {at}: {start} -> {end}, state {state(hand, window)}, {'ANOTHER size' if other else 'its own size'}{', DID NOT MOVE' if start == end else ''}")
            say(f"**{name}, {kind}: another size at {', '.join(took) or 'no edge'}**"); hand.create_resource_object("window", window.id).unmap(); hand.sync()
    finally: done.set()
done = threading.Event()
supported = root.get_full_property(atom("_NET_SUPPORTING_WM_CHECK"), X.AnyPropertyType)
if not supported: say(f"{name}: no window manager runs, nothing is checked"); sys.exit(1)
for kind in ("today", "no maximize", "ordinary"):
    window = make(kind); done.clear(); thread = threading.Thread(target=work, args=([(window, kind)],)); time.sleep(1); thread.start()
    while not done.is_set():
        while d.pending_events():
            got = d.next_event()
            if got.type == X.ButtonPress:  # as gpui does: the press is given to the window manager
                d.ungrab_pointer(got.time); root.send_event(event.ClientMessage(window=window, client_type=atom("_NET_WM_MOVERESIZE"), data=(32, [got.root_x, got.root_y, 8, 1, 1])), event_mask=X.SubstructureRedirectMask | X.SubstructureNotifyMask); d.flush()
        time.sleep(.005)
    thread.join()
