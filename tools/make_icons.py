"""Render the Stash icon set with only the Python standard library.

App icon: orange rounded square with a stack of three cards, the newest in front.
Tray icon: monochrome template glyph (macOS) plus a colour variant (Windows/Linux).
Usage: python3 -I make_icons.py <out_dir>
"""
import math
import os
import struct
import sys
import zlib


def png_bytes(w, h, rgba):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y * w * 4:(y + 1) * w * 4])

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def sd_round_rect(px, py, cx, cy, hw, hh, r):
    qx = abs(px - cx) - hw + r
    qy = abs(py - cy) - hh + r
    outside = math.hypot(max(qx, 0.0), max(qy, 0.0))
    inside = min(max(qx, qy), 0.0)
    return outside + inside - r


def coverage(d, aa):
    # d < 0 inside; smooth over one pixel
    t = 0.5 - d / aa
    return 0.0 if t <= 0 else 1.0 if t >= 1 else t


def over(dst, src_rgb, a):
    r, g, b, da = dst
    sa = a
    oa = sa + da * (1 - sa)
    if oa == 0:
        return (0.0, 0.0, 0.0, 0.0)
    return (
        (src_rgb[0] * sa + r * da * (1 - sa)) / oa,
        (src_rgb[1] * sa + g * da * (1 - sa)) / oa,
        (src_rgb[2] * sa + b * da * (1 - sa)) / oa,
        oa,
    )


# The cards from back to front: centre and half of the size, as shares of the icon's side.
CARDS = ((0.36, 0.170, 0.110), (0.44, 0.215, 0.125), (0.585, 0.265, 0.165))


def render_app(size):
    s = float(size)
    aa = 1.0
    out = bytearray(size * size * 4)
    top = (0.984, 0.710, 0.235)
    bottom = (0.925, 0.545, 0.075)
    ink = (0.122, 0.082, 0.012)
    for y in range(size):
        for x in range(size):
            px, py = x + 0.5, y + 0.5
            v = py / s
            col = (0.0, 0.0, 0.0, 0.0)
            # background squircle-ish rounded square with a 6% margin (macOS grid)
            a = coverage(sd_round_rect(px, py, s / 2, s / 2, s * 0.44, s * 0.44, s * 0.115), aa)
            if a > 0:
                bg = tuple(top[i] * (1 - v) + bottom[i] * v for i in range(3))
                col = over(col, bg, a)
                for (cy, hw, hh), alpha in zip(CARDS, (0.45, 0.70, 1.0)):
                    d = sd_round_rect(px, py, s * 0.5, s * cy, s * hw, s * hh, s * 0.055)
                    if alpha < 1.0:
                        col = over(col, (1, 1, 1), alpha * coverage(d, aa))
                    else:
                        # a gap of the background's colour keeps the front card apart
                        col = over(col, bg, coverage(d - s * 0.018, aa) * a)
                        col = over(col, (1, 1, 1), coverage(d, aa))
                # two lines of text on the front card
                for cy, half in ((0.535, 0.155), (0.635, 0.100)):
                    d = sd_round_rect(px, py, s * (0.315 + half), s * cy, s * half, s * 0.024, s * 0.024)
                    col = over(col, ink, coverage(d, aa))
            r, g, b, al = col
            o = (y * size + x) * 4
            out[o:o + 4] = bytes((int(r * 255 + 0.5), int(g * 255 + 0.5), int(b * 255 + 0.5), int(al * 255 + 0.5)))
    return out


def render_tray(size, rgb):
    """The three cards, drawn as solid glyph in `rgb`."""
    s = float(size)
    aa = 1.0
    out = bytearray(size * size * 4)
    for y in range(size):
        for x in range(size):
            px, py = x + 0.5, y + 0.5
            front = sd_round_rect(px, py, s * 0.5, s * 0.65, s * 0.44, s * 0.27, s * 0.08)
            hole = sd_round_rect(px, py, s * 0.5, s * 0.65, s * 0.44 - s * 0.085, s * 0.27 - s * 0.085, s * 0.03)
            middle = sd_round_rect(px, py, s * 0.5, s * 0.27, s * 0.34, s * 0.042, s * 0.04)
            back = sd_round_rect(px, py, s * 0.5, s * 0.115, s * 0.24, s * 0.042, s * 0.04)
            line = sd_round_rect(px, py, s * 0.42, s * 0.65, s * 0.17, s * 0.042, s * 0.04)
            a = coverage(min(max(front, -hole), middle, back, line), aa)
            o = (y * size + x) * 4
            out[o:o + 4] = bytes((rgb[0], rgb[1], rgb[2], int(a * 255 + 0.5)))
    return out


# Ditto's dot (Ditto2_NoCopyCb.ico, yellow, while it is not connected to the clipboard - blue here, as yellow is lost on orange - and
# Ditto2_NoDb.ico, red, while its database cannot be opened): a disc in the lower right corner,
# nearly a third of the icon across, its centre and its radius as shares of the icon's side.
DOT_CENTRE = 0.82
DOT_RADIUS = 0.155


def dot_distance(px, py, s):
    return math.hypot(px - s * DOT_CENTRE, py - s * DOT_CENTRE) - s * DOT_RADIUS


def with_dot(rgba, size, rgb):
    """The icon with Ditto's dot over it, in `rgb`."""
    s = float(size)
    out = bytearray(rgba)
    for y in range(size):
        for x in range(size):
            a = coverage(dot_distance(x + 0.5, y + 0.5, s), 1.0)
            if a > 0:
                o = (y * size + x) * 4
                dst = tuple(v / 255.0 for v in out[o:o + 4])
                col = over(dst, tuple(v / 255.0 for v in rgb), a)
                out[o:o + 4] = bytes(int(v * 255 + 0.5) for v in col)
    return out


def template_with_dot(size, problem):
    """The menu bar icon of macOS with the dot. Its menu bar draws a picture of one colour, so the dot
    is a shape: the sheets are cut away around it, and while the database cannot be opened an
    exclamation mark is cut out of it."""
    s = float(size)
    out = bytearray(render_tray(size, (0, 0, 0)))
    cx = cy = s * DOT_CENTRE
    for y in range(size):
        for x in range(size):
            px, py = x + 0.5, y + 0.5
            d = dot_distance(px, py, s)
            o = (y * size + x) * 4
            glyph = out[o + 3] / 255.0 * (1 - coverage(d - s * 0.06, 1.0))
            dot = coverage(d, 1.0)
            if problem:
                bar = sd_round_rect(px, py, cx, cy - s * 0.035, s * 0.022, s * 0.065, s * 0.02)
                point = math.hypot(px - cx, py - (cy + s * 0.075)) - s * 0.026
                dot *= 1 - coverage(min(bar, point), 1.0)
            out[o:o + 4] = bytes((0, 0, 0, int(max(glyph, dot) * 255 + 0.5)))
    return out


def write(path, size, data):
    with open(path, "wb") as f:
        f.write(png_bytes(size, size, data))


def write_ico(path, pngs):
    header = struct.pack("<HHH", 0, 1, len(pngs))
    entries = b""
    offset = 6 + 16 * len(pngs)
    blobs = b""
    for size, blob in pngs:
        b = 0 if size >= 256 else size
        entries += struct.pack("<BBBBHHII", b, b, 0, 0, 1, 32, len(blob), offset)
        offset += len(blob)
        blobs += blob
    with open(path, "wb") as f:
        f.write(header + entries + blobs)


# The sizes of a macOS icon, each a PNG under the name Apple has for it.
ICNS = ((b"ic11", 32), (b"ic12", 64), (b"ic07", 128), (b"ic13", 256), (b"ic08", 256), (b"ic14", 512), (b"ic09", 512), (b"ic10", 1024))


def write_icns(path, pngs):
    body = b"".join(kind + struct.pack(">I", len(blob) + 8) + blob for kind, blob in pngs)
    with open(path, "wb") as f:
        f.write(b"icns" + struct.pack(">I", len(body) + 8) + body)


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    cache = {}

    def app(size):
        if size not in cache:
            cache[size] = png_bytes(size, size, render_app(size))
        return cache[size]

    for name, size in (("32x32.png", 32), ("64x64.png", 64), ("128x128.png", 128), ("128x128@2x.png", 256), ("icon.png", 512)):
        with open(os.path.join(out, name), "wb") as f:
            f.write(app(size))
    write_ico(os.path.join(out, "icon.ico"), [(s, app(s)) for s in (16, 24, 32, 48, 64, 256)])

    write_icns(os.path.join(out, "icon.icns"), [(kind, app(size)) for kind, size in ICNS])

    write(os.path.join(out, "tray-template.png"), 44, render_tray(44, (0, 0, 0)))
    write(os.path.join(out, "tray.png"), 64, render_tray(64, (255, 255, 255)))
    write(os.path.join(out, "tray-dark.png"), 64, render_tray(64, (40, 40, 48)))
    # The tray icon while copies are not saved, and while the database cannot be opened.
    write(os.path.join(out, "tray-disconnected.png"), 64, with_dot(render_app(64), 64, (40, 110, 255)))
    write(os.path.join(out, "tray-no-db.png"), 64, with_dot(render_app(64), 64, (255, 0, 0)))
    write(os.path.join(out, "tray-template-disconnected.png"), 44, template_with_dot(44, False))
    write(os.path.join(out, "tray-template-no-db.png"), 44, template_with_dot(44, True))
    print("ok", sorted(os.listdir(out)))


if __name__ == "__main__":
    main()
