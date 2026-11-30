#!/usr/bin/env python3
"""Papel de parede livre do Big Sur, com os 8 quadros do dia à noite (papel de parede dinâmico).

Uso: gerar-papel-livre.py <pasta do pack>
Gera, a partir de papel-de-parede/big-sur-livre.jpg (foto em domínio público, veja CREDITOS.txt):
  <pack>/papeis-de-parede/big-sur-dinamico/Big-Sur-00..07.jpg + solar-Big-Sur.json  (papel-dinamico-mac.py)
  <pack>/papeis-de-parede/wallpapers/mac-big-sur-livre/                              (seletor do KDE, claro e escuro)
Os quadros seguem a ordem que o papel-dinamico-mac.py espera: 0 dia, 1 noite, 2 antes do amanhecer,
3 nascer do sol, 4 meio-dia, 5 fim de tarde, 6 pôr do sol, 7 crepúsculo. A tabela do sol é própria deste projeto.
Precisa de Pillow.
"""
import json
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

AQUI = Path(__file__).resolve().parent
FOTO = AQUI / "papel-de-parede/big-sur-livre.jpg"
CREDITOS = AQUI / "papel-de-parede/CREDITOS.txt"
HORIZONTE = 0.37          # altura do horizonte na foto (fração, de cima)

# quadro: brilho, saturação, (cor, força) no céu, (cor, força) no brilho do horizonte, (cor, força) geral, escurecer embaixo
QUADROS = {
    0: dict(b=1.03, s=1.08, ceu=("#5d8fd6", 0.30), hor=None, tom=None, base=0.10),
    1: dict(b=0.44, s=0.60, ceu=("#0b1d45", 0.60), hor=None, tom=("#0a1838", 0.32), base=0.40),
    2: dict(b=0.40, s=0.65, ceu=("#16305e", 0.55), hor=("#e8955a", 0.45), tom=("#13244a", 0.30), base=0.50),
    3: dict(b=0.62, s=0.80, ceu=("#2f5c8f", 0.45), hor=("#f4b26a", 0.55), tom=("#24406a", 0.18), base=0.40),
    4: dict(b=1.08, s=1.18, ceu=("#3f86e0", 0.42), hor=None, tom=None, base=0.05),
    5: dict(b=0.92, s=1.10, ceu=("#7fa6cf", 0.30), hor=("#ffc070", 0.50), tom=("#ffb050", 0.12), base=0.20),
    6: dict(b=0.68, s=1.05, ceu=("#5a4f86", 0.45), hor=("#ff7f7a", 0.65), tom=("#c05a6a", 0.16), base=0.35),
    7: dict(b=0.46, s=0.80, ceu=("#2c2a62", 0.55), hor=("#f08a6a", 0.40), tom=("#3a2c66", 0.28), base=0.50),
}
# altitude "a" e azimute "z" (manhã < 180 <= tarde) do sol -> quadro "i"; o script usa a altitude mais próxima
TABELA = {
    "ap": {"l": 0, "d": 1},
    "si": [
        {"a": -30, "z": 90, "i": 1}, {"a": -12, "z": 95, "i": 2}, {"a": -3, "z": 100, "i": 3},
        {"a": 12, "z": 110, "i": 0}, {"a": 45, "z": 150, "i": 4},
        {"a": 45, "z": 210, "i": 4}, {"a": 22, "z": 245, "i": 0}, {"a": 9, "z": 255, "i": 5},
        {"a": 1, "z": 265, "i": 6}, {"a": -7, "z": 275, "i": 7}, {"a": -20, "z": 285, "i": 1},
    ],
}


def faixa(tam, ini, fim, de=255, ate=0):
    """Máscara vertical: `de` até a fração `ini` da altura, passando para `ate` até `fim`."""
    w, h = tam
    col = []
    for y in range(h):
        t = min(1.0, max(0.0, (y / h - ini) / max(1e-6, fim - ini)))
        col.append(round(de + (ate - de) * t))
    m = Image.new("L", (1, h))
    m.putdata(col)
    return m.resize((w, h))


def mascaras(foto):
    """(céu, horizonte, embaixo): o céu é a parte clara acima do horizonte (os penhascos ficam de fora)."""
    claro = foto.convert("L").point(lambda v: max(0, min(255, (v - 105) * 255 // 70)))
    ceu = ImageChops.multiply(faixa(foto.size, HORIZONTE - 0.06, HORIZONTE + 0.01), claro)
    perto = ImageChops.multiply(faixa(foto.size, HORIZONTE - 0.16, HORIZONTE, 0, 255),
                                faixa(foto.size, HORIZONTE, HORIZONTE + 0.10))
    # só onde é claro (céu e mar perto do horizonte): o brilho não pinta os penhascos
    claro_mar = foto.convert("L").point(lambda v: max(0, min(255, (v - 70) * 255 // 70)))
    hor = ImageChops.multiply(perto, claro_mar)
    baixo = faixa(foto.size, HORIZONTE + 0.05, 1.0, 0, 255)
    return ceu, hor, baixo


def quadro(foto, masc, p):
    ceu, hor, baixo = masc
    img = ImageEnhance.Color(ImageEnhance.Brightness(foto).enhance(p["b"])).enhance(p["s"])
    if p["tom"]:
        img = Image.blend(img, Image.new("RGB", img.size, p["tom"][0]), p["tom"][1])
    if p["ceu"]:
        cor, f = p["ceu"]
        tinta = Image.blend(img, ImageChops.soft_light(img, Image.new("RGB", img.size, cor)), 1.0)
        tinta = Image.blend(tinta, Image.new("RGB", img.size, cor), f * 0.6)
        img = Image.composite(tinta, img, ceu)
    if p["hor"]:
        cor, f = p["hor"]
        luz = ImageChops.screen(img, Image.new("RGB", img.size, cor))
        img = Image.composite(Image.blend(img, luz, f), img, hor)
    if p["base"]:
        img = Image.composite(Image.blend(img, Image.new("RGB", img.size, "black"), p["base"]), img, baixo)
    return img


def main():
    destino = Path(sys.argv[1]) / "papeis-de-parede"
    din = destino / "big-sur-dinamico"
    pac = destino / "wallpapers/mac-big-sur-livre"
    din.mkdir(parents=True, exist_ok=True)
    foto = Image.open(FOTO).convert("RGB")
    masc = mascaras(foto)
    for i, p in QUADROS.items():
        quadro(foto, masc, p).save(din / f"Big-Sur-{i:02d}.jpg", quality=86, optimize=True, progressive=True)
    (din / "solar-Big-Sur.json").write_text(json.dumps(TABELA, indent=1) + "\n")
    shutil.copy(CREDITOS, destino / "CREDITOS.txt")
    w, h = foto.size
    for sub, i in (("images", TABELA["ap"]["l"]), ("images_dark", TABELA["ap"]["d"])):
        (pac / "contents" / sub).mkdir(parents=True, exist_ok=True)
        shutil.copy(din / f"Big-Sur-{i:02d}.jpg", pac / "contents" / sub / f"{w}x{h}.jpg")
    (pac / "metadata.json").write_text(json.dumps({"KPlugin": {
        "Authors": [{"Name": "Thomas Marban (foto, CC0)"}], "Id": "mac-big-sur-livre",
        "License": "CC0-1.0", "Name": "Big Sur"}}, indent=2, ensure_ascii=False) + "\n")
    tela_inicial(Path(sys.argv[1]), din)
    print(f"papel de parede livre: 8 quadros em {din}")


def cobrir(img, w, h):
    """Redimensiona e corta ao centro para preencher w x h."""
    f = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * f), round(img.height * f)), Image.LANCZOS)
    x, y = (img.width - w) // 2, (img.height - h) // 2
    return img.crop((x, y, x + w, y + h))


def tela_inicial(pack, din):
    """Fundo da tela de abertura e prévias do tema global (WhiteSur) a partir dos quadros livres."""
    lf = pack / "arquivos/look-and-feel/com.github.vinceliuice.WhiteSurLiquid-dark/contents"
    if not lf.is_dir():
        return
    (lf / "splash/images").mkdir(parents=True, exist_ok=True)
    (lf / "previews").mkdir(parents=True, exist_ok=True)
    noite = cobrir(Image.open(din / "Big-Sur-01.jpg"), 1920, 1080)
    fundo = ImageEnhance.Brightness(noite.filter(ImageFilter.GaussianBlur(28))).enhance(0.85)
    fundo.save(lf / "splash/images/background.png", optimize=True)
    fundo.resize((172, 105), Image.LANCZOS).save(lf / "previews/splash.png", optimize=True)
    dia = cobrir(Image.open(din / "Big-Sur-00.jpg"), 1920, 1080)
    dia.save(lf / "previews/fullscreenpreview.jpg", quality=86, optimize=True)
    dia.resize((172, 105), Image.LANCZOS).save(lf / "previews/preview.png", optimize=True)


if __name__ == "__main__":
    main()
