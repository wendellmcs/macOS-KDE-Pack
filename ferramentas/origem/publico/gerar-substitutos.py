#!/usr/bin/env python3
"""Substitutos livres para o material da Apple, usados na variante pública do pacote.

Uso: gerar-substitutos.py <pasta do pack>   (a cópia em que o gerar-run.sh --publico já apagou o material-apple.txt)

- SF Symbols dos widgets (PNG 64 px) -> ícones simbólicos do Breeze (KDE, LGPL-3.0), em branco;
- maçã e lupa da barra -> start-here-kde e system-search do Breeze, no mesmo enquadramento (62% do ícone);
- Central de Controle e Apps -> desenhos próprios do projeto;
- Lixeira do Dock -> user-trash do tema MacOS-Like (já incluído);
- ladrilho dos ícones -> squircle desenhado aqui (superelipse), sem partir de ícone do Mac;
- ícones do Dock trocados por PNG do Mac -> originais do tema MacOS-Like (publico/icones).
Precisa de Pillow, ImageMagick e dos ícones do Breeze (/usr/share/icons/breeze*).
"""
import base64
import io
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

AQUI = Path(__file__).resolve().parent
MAGICK = "magick" if shutil.which("magick") else "convert"
BREEZE = [Path("/usr/share/icons/breeze-dark"), Path("/usr/share/icons/breeze")]

# nome do PNG (SF Symbol) -> ícones do Breeze, o primeiro que existir
SIMBOLOS = {
    "magnifyingglass": ["system-search-symbolic"],
    "square.grid.2x2": ["view-app-grid-symbolic", "view-grid-symbolic"],
    "folder": ["folder-symbolic"],
    "doc": ["text-x-generic-symbolic", "document-edit-symbolic", "document-new-symbolic"],
    "airplayvideo": ["preferences-desktop-display-randr-symbolic", "monitor-symbolic", "tv-symbolic"],
    "camera.fill": ["camera-photo-symbolic"],
    "circle.lefthalf.filled": ["contrast", "color-mode-invert-text"],
    "moon.fill": ["weather-clear-night-symbolic"],
    "rectangle.on.rectangle": ["window-duplicate-symbolic", "virtual-desktops-symbolic"],
    "rectangle.split.3x1": ["view-split-left-right-symbolic"],
    "speaker.slash.fill": ["audio-volume-muted-symbolic"],
    "speaker.wave.3.fill": ["audio-volume-high-symbolic"],
    "sun.max.fill": ["brightness-high-symbolic", "weather-clear-symbolic"],
    "switch.2": ["configure-symbolic", "settings-configure-symbolic"],
    "wifi": ["network-wireless-symbolic"],
}


def achar(nomes, temas=BREEZE):
    for nome in nomes:
        for t in temas:
            achados = sorted(t.rglob(f"{nome}.svg"), key=lambda p: (("symbolic" not in p.parts), p.parts))
            if achados:
                return achados[-1]
    sys.exit(f"ERRO: nenhum destes ícones foi achado em {', '.join(map(str, temas))}: {', '.join(nomes)}")


def branco(svg):
    """SVG simbólico do Breeze com a cor do texto em branco (a cor vem de uma folha de estilo)."""
    t = svg.read_text()
    t = re.sub(r"(\.ColorScheme-Text\s*\{\s*color:\s*)#[0-9a-fA-F]{3,6}", r"\g<1>#ffffff", t)
    return t


def render(svg_texto, lado, miolo, so_branco=True):
    with tempfile.TemporaryDirectory() as td:
        src, out = Path(td) / "i.svg", Path(td) / "o.png"
        src.write_text(svg_texto)
        subprocess.run([MAGICK, "-background", "none", "-density", "1200", str(src), "-resize", f"{miolo}x{miolo}",
                        "-gravity", "center", "-extent", f"{lado}x{lado}", f"PNG32:{out}"],
                       check=True, capture_output=True, timeout=120)
        img = Image.open(out).convert("RGBA")
    if so_branco:   # símbolo: só a forma importa
        a = img.getchannel("A")
        img = Image.new("RGBA", img.size, (255, 255, 255, 255))
        img.putalpha(a)
    return img


def svg_com_png(img, lado_svg=64, frac=0.62):
    """Ícone SVG com o PNG embutido ocupando `frac` do quadro (mesmo enquadramento do original)."""
    buf = io.BytesIO(); img.save(buf, "PNG")
    w = lado_svg * frac; x = (lado_svg - w) / 2
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{lado_svg}" '
            f'height="{lado_svg}" viewBox="0 0 {lado_svg} {lado_svg}"><image x="{x:.2f}" y="{x:.2f}" width="{w:.2f}" '
            f'height="{w:.2f}" xlink:href="data:image/png;base64,{base64.b64encode(buf.getvalue()).decode()}"/></svg>\n')


def ladrilho(lado=1024, ini=100, tam=824, n=5.0):
    """Squircle (superelipse |x|^n + |y|^n <= 1) escuro com filete claro no topo e sombra, + máscara."""
    ss = 4
    L = lado * ss
    m = Image.new("L", (L, L), 0)
    d = ImageDraw.Draw(m)
    c = (ini + tam / 2) * ss; r = tam / 2 * ss
    for y in range(int(ini * ss), int((ini + tam) * ss)):
        dy = abs((y + 0.5 - c) / r)
        if dy >= 1:
            continue
        dx = (1 - dy ** n) ** (1 / n) * r
        d.line([(round(c - dx), y), (round(c + dx) - 1, y)], fill=255)
    alfa = m.resize((lado, lado), Image.LANCZOS)
    masc = alfa.point(lambda v: 255 if v >= 128 else 0)
    # corpo: degradê vertical 37 -> 17
    corpo = Image.new("RGBA", (lado, lado))
    for y in range(lado):
        f = min(max((y - ini) / tam, 0), 1)
        v = round(37 - 20 * f)
        corpo.paste((v, v, v, 255), (0, y, lado, y + 1))
    corpo.putalpha(alfa)
    # filete: borda interna de ~5 px, forte no topo e sumindo até 1/4 da altura
    borda = ImageChops.subtract(alfa, alfa.filter(ImageFilter.MinFilter(11)))
    peso = Image.new("L", (lado, lado))
    for y in range(lado):
        f = 1 - min(max((y - ini) / (tam * 0.25), 0), 1)
        peso.paste(round(255 * f * 0.75), (0, y, lado, y + 1))
    filete = Image.new("RGBA", (lado, lado), (200, 200, 202, 255))
    filete.putalpha(ImageChops.multiply(borda, peso))
    # sombra suave embaixo
    sombra = Image.new("RGBA", (lado, lado), (0, 0, 0, 255))
    sa = Image.new("L", (lado, lado)); sa.paste(alfa.point(lambda v: v * 0.35), (0, 12))
    sombra.putalpha(sa.filter(ImageFilter.GaussianBlur(18)))
    out = Image.alpha_composite(sombra, corpo)
    out = Image.alpha_composite(out, filete)
    return out, masc


def main(pack):
    A = pack / "arquivos"
    feitos = []
    # 1) SF Symbols dos widgets
    for w in ("org.mac.apps", "org.mac.spotlight", "org.mac.controlcenter"):
        d = A / "plasmoids" / w / "contents/icons"
        d.mkdir(parents=True, exist_ok=True)      # no git a pasta pode ter só o material da Apple
        for nome in (["magnifyingglass"] if w == "org.mac.apps" else
                     ["magnifyingglass", "square.grid.2x2", "folder", "doc"] if w == "org.mac.spotlight" else
                     [k for k in SIMBOLOS if k not in ("magnifyingglass", "square.grid.2x2", "folder", "doc")]):
            render(branco(achar(SIMBOLOS[nome])), 64, 52).save(d / f"{nome}.png", optimize=True)
            feitos.append(f"{w}/{nome}.png")
    # 2) barra de menus
    h = A / "icons/hicolor/scalable/apps"
    h.mkdir(parents=True, exist_ok=True)
    for nome, fonte in (("mac-apple-logo", ["start-here-kde-symbolic"]), ("mac-spotlight", ["system-search-symbolic"])):
        (h / f"{nome}.svg").write_text(svg_com_png(render(branco(achar(fonte)), 128, 128)))
        feitos.append(f"hicolor/{nome}.svg")
    shutil.copy2(h / "mac-controlcenter-symbolic.svg", h / "mac-controlcenter-sf.svg")
    shutil.copy2(AQUI / "icones/mac-launchpad.svg", h / "mac-launchpad.svg")
    feitos += ["hicolor/mac-controlcenter-sf.svg", "hicolor/mac-launchpad.svg"]
    # 3) ícones do Dock: originais do tema MacOS-Like
    t = A / "icons/MacOS-Like-Dark/apps/scalable"
    for f in sorted((AQUI / "icones").glob("*.svg")):
        if f.name != "mac-launchpad.svg":
            shutil.copy2(f, t / f.name); feitos.append(f"MacOS-Like-Dark/{f.name}")
    # 4) Lixeira e ladrilho
    i = A / "mac-layout/icons"
    i.mkdir(parents=True, exist_ok=True)
    tema = [A / "icons/MacOS-Like-Dark"]
    for nome, fonte in (("mac-trash-real", ["user-trash"]), ("mac-trash-full-real", ["user-trash-full"])):
        render(achar(fonte, tema).read_text(), 256, 210, so_branco=False).save(i / f"{nome}.png", optimize=True)
        feitos.append(f"mac-layout/icons/{nome}.png")
    vazio, masc = ladrilho()
    vazio.save(i / "ladrilho-mac.png", optimize=True); masc.save(i / "ladrilho-mac-mascara.png", optimize=True)
    feitos += ["mac-layout/icons/ladrilho-mac.png", "mac-layout/icons/ladrilho-mac-mascara.png"]
    # 5) tela de abertura (splash do WhiteSur): logo do KDE em branco no lugar da maçã; o fundo e as
    #    prévias saem da foto livre do Big Sur (gerar-papel-livre.py)
    s = A / "look-and-feel/com.github.vinceliuice.WhiteSurLiquid-dark/contents/splash/images"
    s.mkdir(parents=True, exist_ok=True)
    (s / "logo.svg").write_text(svg_com_png(render(branco(achar(["start-here-kde-symbolic"])), 256, 256), 450, 0.24))
    feitos.append("splash/logo.svg")
    print(f"substitutos: {len(feitos)}")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not (Path(sys.argv[1]) / "arquivos").is_dir():
        sys.exit(__doc__)
    main(Path(sys.argv[1]))
