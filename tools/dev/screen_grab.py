"""Real screen captures of a windowed Godot run (Crusade War 2 Task 6 round 2).

The behaviour harness (`--case=cw2play --screen --out=<dir>`) writes <dir>/want_<name>.txt and waits for <dir>/done_<name>.txt; this script watches <dir>, brings the game window to the
front, copies its rectangle from the screen with PIL's ImageGrab (so the HUD, banners and tags show) to <dir>/<prefix>screen_<name>.png and writes the done file.
usage: python tools/dev/screen_grab.py <outdir> [prefix=r2_] [seconds=600] [title fragment=VFX Prove (DEBUG)]
"""
import ctypes, os, sys, time
from ctypes import wintypes
from PIL import ImageGrab

user32 = ctypes.windll.user32
user32.SetProcessDPIAware()
out = sys.argv[1]
prefix = sys.argv[2] if len(sys.argv) > 2 else "r2_"
secs = int(sys.argv[3]) if len(sys.argv) > 3 else 600
frag = sys.argv[4] if len(sys.argv) > 4 else "VFX Prove (DEBUG)"


def windows():
    found = []
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(h, _):
        if user32.IsWindowVisible(h):
            n = user32.GetWindowTextLengthW(h)
            if n:
                buf = ctypes.create_unicode_buffer(n + 1)
                user32.GetWindowTextW(h, buf, n + 1)
                found.append((h, buf.value))
        return True
    user32.EnumWindowsProc = cb
    user32.EnumWindows(cb, 0)
    return found


def game_window():
    # the game's own window: its title carries the engine name (and not the console host's path)
    for h, t in windows():
        if frag.lower() in t.lower() and "console" not in t.lower() and ".exe" not in t.lower():
            return h, t
    return None, ""


seen = set()
end = time.time() + secs
while time.time() < end:
    for f in sorted(os.listdir(out)):
        if f.startswith("want_") and f.endswith(".txt") and f not in seen:
            seen.add(f)
            name = f[5:-4]
            h, t = game_window()
            if h:
                user32.ShowWindow(h, 9)
                user32.SetForegroundWindow(h)
                time.sleep(0.3)
                r = wintypes.RECT()
                user32.GetWindowRect(h, ctypes.byref(r))
                ImageGrab.grab(bbox=(r.left, r.top, r.right, r.bottom), all_screens=True).save(os.path.join(out, "%sscreen_%s.png" % (prefix, name)))
            else:
                print("no game window for", name, [t for _, t in windows()][:8], flush=True)
            open(os.path.join(out, "done_%s.txt" % name), "w").write("ok")
    time.sleep(0.1)
