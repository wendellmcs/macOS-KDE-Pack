#!/usr/bin/env python3
"""Gera o tema de cursor "macOS-27" (Xcursor) a partir dos PNGs coletados no Mac.

Uso: python3 -I gerar-cursores-mac.py <pasta Mac-referencia/cursores>
Saída: ~/.local/share/icons/macOS-27-cursors  (herda WhiteSur-cursors para o que faltar,
ex.: cursor de espera animado, que a Apple não expõe).
"""
import json, os, shutil, struct, subprocess, sys, tempfile

# ImageMagick 7 tem `magick`; o 6 (Debian/Ubuntu) tem `convert` e `identify` separados
IM7 = bool(shutil.which("magick"))
CONVERT = ["magick"] if IM7 else ["convert"]
IDENTIFY = ["magick", "identify"] if IM7 else ["identify"]

SRC = sys.argv[1]
OUT = os.path.expanduser("~/.local/share/icons/macOS-27-cursors")
NOMINAL = [24, 30, 36, 48, 60, 72]   # 1x, 1.25x, 1.5x, 2x, 2.5x, 3x

info = json.load(open(os.path.join(SRC, "cursores.json")))

def files_for(name):
    """Retorna [(arquivo_1x, arquivo_2x, hotspot_1x)]"""
    if name in info:
        reps = info[name]["reps"]
        return os.path.join(SRC, f"{name}-{reps[0]}.png"), os.path.join(SRC, f"{name}-{reps[-1]}.png"), tuple(info[name]["hotSpot"])
    extra = {
        "seta": ("seta-nativo-28x40.png", "seta-nativo-56x80.png", (4, 4)),
        "texto-ibeam": ("texto-ibeam-nativo-23x22.png", "texto-ibeam-nativo-46x44.png", (11, 11)),
        "ajuda": ("helpCursor-nativo-18x18.png", "helpCursor-nativo-36x36.png", (8, 8)),
        "ocupado": ("busyButClickableCursor-nativo-28x40.png", "busyButClickableCursor-nativo-56x80.png", (4, 4)),
        "diag-nesw": ("windowResizeNorthEastSouthWestCursor-nativo-22x22.png", "windowResizeNorthEastSouthWestCursor-nativo-44x44.png", (11, 11)),
        "diag-nwse": ("windowResizeNorthWestSouthEastCursor-nativo-22x22.png", "windowResizeNorthWestSouthEastCursor-nativo-44x44.png", (11, 11)),
    }[name]
    return os.path.join(SRC, extra[0]), os.path.join(SRC, extra[1]), extra[2]

# nome-fonte -> nomes de cursor X11/CSS
MAP = {
    "seta": ["default", "left_ptr", "arrow", "top_left_arrow", "right_ptr"],
    "texto-ibeam": ["text", "xterm", "ibeam"],
    "texto-vertical": ["vertical-text"],
    "mao-apontando": ["pointer", "hand2", "hand1", "pointing_hand", "e29285e634086352946a0e7090d73106"],
    "mao-aberta": ["grab", "openhand", "fleur-open", "5aca4d189052212118709018842178c0"],
    "mao-fechada": ["grabbing", "closedhand", "dnd-move", "dnd-none", "208530c400c041818281048008011002"],
    "ajuda": ["help", "question_arrow", "whats_this", "left_ptr_help", "5c6cd98b3f3ebcb1f9c7f1c204630408", "d9ce0ab605698f320427677b458ad60b"],
    "ocupado": ["progress", "left_ptr_watch", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd", "3ecb610c1bf2410f44200f48c40d3599"],
    "mira": ["crosshair", "cross", "tcross", "cross_reverse", "diamond_cross"],
    "operacao-proibida": ["not-allowed", "no-drop", "forbidden", "crossed_circle", "circle", "03b6e0fcb3499374a867c041f52298f0"],
    "copiar-arrastar": ["copy", "dnd-copy", "1081e37283d90000800003c07f3ef6bf", "6407b0e94181790501fd1e167b474872"],
    "link-arrastar": ["alias", "link", "dnd-link", "3085a0e285430894940527032f8b26df", "640fb0e74195791501fd1ed57b41487f"],
    "menu-contexto": ["context-menu"],
    "redim-cima": ["n-resize", "top_side"],
    "redim-baixo": ["s-resize", "bottom_side"],
    "redim-dir": ["e-resize", "right_side"],
    "redim-esq": ["w-resize", "left_side"],
    "redim-cima-baixo": ["ns-resize", "row-resize", "sb_v_double_arrow", "v_double_arrow", "size_ver", "split_v", "00008160000006810000408080010102", "2870a09082c103050810ffdffffe0204"],
    "redim-esq-dir": ["ew-resize", "col-resize", "sb_h_double_arrow", "h_double_arrow", "size_hor", "split_h", "028006030e0e7ebffc7f7070c0600140", "14fef782d02440884392942c11205230"],
    "diag-nesw": ["nesw-resize", "ne-resize", "sw-resize", "size_bdiag", "top_right_corner", "bottom_left_corner", "fcf1c3c7cd4491d801f1e1c78f100000", "50585d75b494802d0151028115016902"],
    "diag-nwse": ["nwse-resize", "nw-resize", "se-resize", "size_fdiag", "top_left_corner", "bottom_right_corner", "c7088f0f3e6c8088236ef8e1e3e70000", "38c5dff7c7b8962045400281044508d2"],
}

def load_rgba(path, w, h):
    raw = subprocess.run([*CONVERT, path, "-resize", f"{w}x{h}!", "-depth", "8", "RGBA:-"], capture_output=True, check=True).stdout
    return raw

def argb_premul(raw):
    out = bytearray()
    for i in range(0, len(raw), 4):
        r, g, b, a = raw[i], raw[i+1], raw[i+2], raw[i+3]
        r, g, b = r * a // 255, g * a // 255, b * a // 255
        out += struct.pack("<I", (a << 24) | (r << 16) | (g << 8) | b)
    return bytes(out)

def size_of(path):
    w, h = subprocess.run([*IDENTIFY, "-format", "%w %h", path], capture_output=True, text=True, check=True).stdout.split()
    return int(w), int(h)

def build(src):
    f1, f2, (hx, hy) = files_for(src)
    w1, h1 = size_of(f1)
    images = []
    for nom in NOMINAL:
        s = nom / 24.0
        w, h = max(1, round(w1 * s)), max(1, round(h1 * s))
        base = f1 if s <= 1.0 else f2
        px = argb_premul(load_rgba(base, w, h))
        images.append((nom, w, h, min(w - 1, round(hx * s)), min(h - 1, round(hy * s)), px))
    # formato Xcursor
    ntoc = len(images)
    header = struct.pack("<4sIII", b"Xcur", 16, 0x10000, ntoc)
    pos = 16 + ntoc * 12
    toc, chunks = b"", b""
    for nom, w, h, x, y, px in images:
        toc += struct.pack("<III", 0xfffd0002, nom, pos)
        chunk = struct.pack("<IIIIIIIII", 36, 0xfffd0002, nom, 1, w, h, x, y, 0) + px
        chunks += chunk
        pos += len(chunk)
    return header + toc + chunks

os.makedirs(os.path.join(OUT, "cursors"), exist_ok=True)
for src, names in MAP.items():
    data = build(src)
    first = os.path.join(OUT, "cursors", names[0])
    open(first, "wb").write(data)
    for n in names[1:]:
        p = os.path.join(OUT, "cursors", n)
        if os.path.lexists(p): os.remove(p)
        os.symlink(names[0], p)
    print("ok", src, "->", len(names), "nomes")

open(os.path.join(OUT, "index.theme"), "w").write(
    "[Icon Theme]\nName=macOS 27\nComment=Cursores do macOS 27 (gerados a partir do Mac do usuário)\nInherits=WhiteSur-cursors\n")
open(os.path.join(OUT, "cursor.theme"), "w").write("[Icon Theme]\nInherits=macOS-27-cursors\n")
print("Tema em", OUT)
