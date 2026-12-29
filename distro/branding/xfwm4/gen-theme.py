#!/usr/bin/env python3
"""Generate the AuraOS xfwm4 window-decoration theme.

xfwm4 (the window manager used by the LXQt session) draws its decorations from
a directory of XPM images plus a ``themerc`` file.  This script writes that
directory from the AuraOS palette so the look is branded and reproducible, with
no image tooling needed at build time (XPM is plain text).

Image sizes match the upstream Breeze theme exactly (xfwm4 assumes those
metrics): title strips 5x29, corners 8x29, edges 5x5, buttons 18x18.

Usage:
    python3 gen-theme.py <output-dir>

The generated directory is committed under
``packaging/auraos-branding/root/usr/share/themes/AuraOS/xfwm4`` and shipped by
the auraos-branding package; re-run this script after changing the palette.
"""

import os
import sys

# --- palette -------------------------------------------------------------
ACCENT      = "#2563EB"   # AuraOS blue (titlebar accent line, pressed state)
TITLE_TOP   = "#2A3172"   # active titlebar gradient (top -> bottom)
TITLE_BOT   = "#171C42"
TITLE_TOP_I = "#252A44"   # inactive titlebar gradient
TITLE_BOT_I = "#1A1E33"
BORDER      = "#39428A"   # active window frame
BORDER_I    = "#232841"   # inactive window frame
GLYPH       = "#E8EAF6"   # active button glyph
GLYPH_DIM   = "#98A1C4"   # inactive button glyph
GLYPH_HOVER = "#FFFFFF"
HOVER_BG    = "#3A4187"
PRESS_BG    = ACCENT
CLOSE_PRESS = "#DC2626"

TITLE_W, TITLE_H = 5, 29
CORNER_W, CORNER_H = 8, 29
EDGE = 5
BTN = 18

CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"


def lerp(c1, c2, t):
    a = tuple(int(c1[i:i + 2], 16) for i in (1, 3, 5))
    b = tuple(int(c2[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02X%02X%02X" % tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(w, h, top, bottom, accent_bottom=None):
    rows = []
    for y in range(h):
        c = lerp(top, bottom, y / (h - 1))
        rows.append([c] * w)
    if accent_bottom is not None:
        rows[-1] = [accent_bottom] * w
    return rows


def solid(w, h, color):
    return [[color] * w for _ in range(h)]


def blank(w, h):
    return [[None] * w for _ in range(h)]


def xpm(name, rows):
    h, w = len(rows), len(rows[0])
    palette = []
    for row in rows:
        for c in row:
            if c is not None and c not in palette:
                palette.append(c)
    cmap = {None: " "}
    used = {" "}
    for c in palette:
        ch = next(x for x in CHARS if x not in used)
        used.add(ch)
        cmap[c] = ch
    out = ["/* XPM */",
           "static char * %s_xpm[] = {" % name,
           '"%d %d %d 1",' % (w, h, len(palette) + 1),
           '" 	c None",']
    for c in palette:
        out.append('"%s	c %s",' % (cmap[c], c))
    for i, row in enumerate(rows):
        line = '"%s"' % "".join(cmap[c] for c in row)
        out.append(line + ("," if i != h - 1 else ""))
    out.append("};")
    return "\n".join(out) + "\n"


# --- button glyphs (18x18) ----------------------------------------------
def px(img, x, y, c):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = c


def glyph_close(c):
    img = blank(BTN, BTN)
    for i in range(8):
        for t in (0, 1):
            px(img, 5 + i + t, 5 + i, c)
            px(img, 12 - i - t, 5 + i, c)
    return img


def glyph_minimize(c):
    img = blank(BTN, BTN)
    for y in (11, 12):
        for x in range(5, 13):
            px(img, x, y, c)
    return img


def glyph_square(c, x0, y0, size):
    img = blank(BTN, BTN)
    for x in range(x0, x0 + size):
        px(img, x, y0, c)
        px(img, x, y0 + size - 1, c)
    for y in range(y0, y0 + size):
        px(img, x0, y, c)
        px(img, x0 + size - 1, y, c)
    return img


def glyph_maximize(c):
    return glyph_square(c, 5, 5, 8)


def glyph_maximize_toggled(c):
    img = glyph_square(c, 6, 6, 7)
    front = glyph_square(c, 3, 3, 7)
    for y in range(9):
        for x in range(9):
            if front[y][x] is not None:
                img[y][x] = front[y][x]
    return img


def glyph_chevron(c, up):
    img = blank(BTN, BTN)
    apex_y = 7 if up else 11
    step = 1 if up else -1
    for i in range(5):
        y = apex_y + i * step
        for t in (0, 1):
            px(img, 8 - i, y + t, c)
            px(img, 9 + i, y + t, c)
    return img


def glyph_stick(c, filled):
    img = blank(BTN, BTN)
    cx, cy = 8, 8
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            d2 = dx * dx + dy * dy
            if filled and d2 <= 9:
                px(img, cx + dx, cy + dy, c)
            elif not filled and 4 <= d2 <= 9:
                px(img, cx + dx, cy + dy, c)
    return img


def glyph_menu(c):
    img = blank(BTN, BTN)
    for y in (6, 9, 12):
        for x in range(4, 14):
            px(img, x, y, c)
    return img


def with_bg(glyph, bg):
    if bg is None:
        return glyph
    img = [row[:] for row in glyph]
    for y in range(BTN):
        for x in range(BTN):
            if img[y][x] is None:
                img[y][x] = bg
    return img


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: gen-theme.py <output-dir>")
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)

    files = {}

    # Title strips (all identical -> a clean vertical gradient however xfwm4
    # tiles them across the bar) and the two top corners.
    for n in range(1, 6):
        files["title-%d-active" % n] = gradient(TITLE_W, TITLE_H, TITLE_TOP, TITLE_BOT, ACCENT)
        files["title-%d-inactive" % n] = gradient(TITLE_W, TITLE_H, TITLE_TOP_I, TITLE_BOT_I)
    files["top-left-active"] = gradient(CORNER_W, CORNER_H, TITLE_TOP, TITLE_BOT, ACCENT)
    files["top-left-inactive"] = gradient(CORNER_W, CORNER_H, TITLE_TOP_I, TITLE_BOT_I)
    files["top-right-active"] = gradient(CORNER_W, CORNER_H, TITLE_TOP, TITLE_BOT, ACCENT)
    files["top-right-inactive"] = gradient(CORNER_W, CORNER_H, TITLE_TOP_I, TITLE_BOT_I)

    # Window frame edges.
    for edge in ("left", "right", "bottom", "bottom-left", "bottom-right"):
        files[edge + "-active"] = solid(EDGE, EDGE, BORDER)
        files[edge + "-inactive"] = solid(EDGE, EDGE, BORDER_I)

    # Buttons.  (glyph function, name)
    buttons = {
        "close": glyph_close,
        "hide": glyph_minimize,
        "maximize": glyph_maximize,
        "maximize-toggled": glyph_maximize_toggled,
        "shade": lambda c: glyph_chevron(c, up=True),
        "shade-toggled": lambda c: glyph_chevron(c, up=False),
        "stick": lambda c: glyph_stick(c, filled=True),
        "stick-toggled": lambda c: glyph_stick(c, filled=False),
        "menu": glyph_menu,
    }
    for name, fn in buttons.items():
        files[name + "-active"] = with_bg(fn(GLYPH), None)
        files[name + "-inactive"] = with_bg(fn(GLYPH_DIM), None)
        files[name + "-prelight"] = with_bg(fn(GLYPH_HOVER), HOVER_BG)
        pressed_bg = CLOSE_PRESS if name == "close" else PRESS_BG
        files[name + "-pressed"] = with_bg(fn(GLYPH_HOVER), pressed_bg)

    # Breeze ships no menu-prelight; xfwm4 falls back to menu-active.
    del files["menu-prelight"]

    for name, rows in files.items():
        with open(os.path.join(out, name + ".xpm"), "w") as fh:
            fh.write(xpm(name.replace("-", "_"), rows))

    themerc = """# AuraOS xfwm4 window theme.
# Generated by distro/branding/xfwm4/gen-theme.py - do not edit by hand.
active_text_color=#F5F7FF
inactive_text_color=#A9B0CE
title_shadow_active=false
title_shadow_inactive=false
title_alignment=center
button_offset=2
button_spacing=4
full_width_title=true
maximized_offset=0
show_app_icon=true
title_horizontal_offset=0
title_vertical_offset_active=1
title_vertical_offset_inactive=1
"""
    with open(os.path.join(out, "themerc"), "w") as fh:
        fh.write(themerc)

    print("wrote %d xpm files + themerc to %s" % (len(files), out))


if __name__ == "__main__":
    main()
