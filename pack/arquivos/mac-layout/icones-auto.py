#!/usr/bin/python3 -I
"""Ícones estilo Mac automáticos para apps novos.

Para cada app do menu cujo ícone NÃO existe com o nome exato no tema
MacOS-Like-Dark, gera <nome>.svg no tema no padrão do Dock (ladrilho
squircle do Mac, 206/256, tom escuro):
  1. se houver um PNG do Mac real em referencia-mac/icones (ver _achar_ref) com o mesmo Name= do app, usa ele;
  2. se o ícone do app já é um ladrilho (quadrado/arredondado), recorta no formato do Mac;
  3. senão, põe o ícone do app sobre o ladrilho escuro do Mac.

Uso:
  icones-auto.py               processa apps novos (o vigia systemd chama assim)
  icones-auto.py --base        marca todos os apps atuais como já vistos (não mexe em nada)
  icones-auto.py --todos       converte todos os apps atuais sem ícone no tema (usado na instalação)
  icones-auto.py --previa DIR  gera prévias dos apps atuais em DIR, sem aplicar
  icones-auto.py --aplicar ID  força gerar para um app (ID = nome do .desktop sem extensão)
  icones-auto.py --reverter ID | --reverter-todos   apaga ícones gerados
  icones-auto.py --listar      mostra o que foi gerado
"""
import json, os, re, shutil, subprocess, sys, tempfile, time
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter, ImageMath

# ImageMagick 7 tem `magick`; o 6 (Debian/Ubuntu) só tem `convert`, com as mesmas opções usadas aqui
MAGICK = "magick" if shutil.which("magick") else "convert"

HOME = Path.home()
TEMA = HOME / ".local/share/icons/MacOS-Like-Dark"
DESTINO = TEMA / "apps/scalable"
# ícones reais do Mac (opcional, só para uso pessoal): $MAC_REFERENCIA/icones ou
# ~/.local/share/mac-layout/referencia-mac/icones (pode ser um link para a pasta com os PNGs tirados do seu Mac)
def _achar_ref():
    if os.environ.get("MAC_REFERENCIA"):
        return Path(os.environ["MAC_REFERENCIA"]) / "icones"
    p = HOME / ".local/share/mac-layout/referencia-mac/icones"
    return p if p.is_dir() else HOME / ".sem-referencia-mac"
REF = _achar_ref()
MODELO = REF / "Claude.png"          # ladrilho escuro real do Mac (asterisco é apagado)
ESTADO = HOME / ".local/share/mac-layout/icones-auto/estado.json"
LOG = HOME / ".local/share/mac-layout/icones-auto/log.txt"
MARCA = "<!-- gerado por icones-auto.py -->"

DIRS_APPS = [
    HOME / ".local/share/applications",
    HOME / ".local/share/flatpak/exports/share/applications",
    Path("/var/lib/flatpak/exports/share/applications"),
    Path("/usr/local/share/applications"),
    Path("/usr/share/applications"),
]
BASES_ICONES = [
    HOME / ".local/share/icons",
    HOME / ".local/share/flatpak/exports/share/icons",
    Path("/var/lib/flatpak/exports/share/icons"),
    Path("/usr/local/share/icons"),
    Path("/usr/share/icons"),
]
TEMAS_FONTE = ["hicolor", "breeze", "breeze-dark"]
PIXMAPS = [Path("/usr/share/pixmaps"), HOME / ".local/share/pixmaps"]

N = 1024                 # trabalho em 1024; ladrilho do Mac = 824 em (100,100)
T0, TL = 100, 824
SAIDA = 512              # PNG embutido no SVG


def log(msg):
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with LOG.open("a") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + msg + "\n")


def carregar_estado():
    try:
        return json.loads(ESTADO.read_text())
    except Exception:
        return {"vistos": [], "gerados": {}}


def salvar_estado(e):
    ESTADO.parent.mkdir(parents=True, exist_ok=True)
    e["vistos"] = sorted(set(e["vistos"]))
    ESTADO.write_text(json.dumps(e, indent=1, ensure_ascii=False))


# ---------- .desktop ----------
def ler_desktop(p):
    d, sec = {}, None
    try:
        for ln in p.read_text(errors="replace").splitlines():
            ln = ln.strip()
            if ln.startswith("["):
                sec = ln
                continue
            if sec == "[Desktop Entry]" and "=" in ln and not ln.startswith("#"):
                k, v = ln.split("=", 1)
                d.setdefault(k.strip(), v.strip())
    except Exception:
        return None
    return d


def apps_visiveis():
    """{id: (caminho, dados)} com precedência como no XDG (o primeiro vence)."""
    apps = {}
    for base in DIRS_APPS:
        if not base.is_dir():
            continue
        for p in sorted(base.glob("*.desktop")):
            i = p.stem
            if i in apps:
                continue
            d = ler_desktop(p)
            apps[i] = (p, d)
    out = {}
    for i, (p, d) in apps.items():
        if not d or d.get("Type") != "Application":
            continue
        if d.get("NoDisplay", "").lower() == "true" or d.get("Hidden", "").lower() == "true":
            continue
        osi = d.get("OnlyShowIn")
        if osi and "KDE" not in osi.split(";"):
            continue
        if d.get("NotShowIn") and "KDE" in d["NotShowIn"].split(";"):
            continue
        if not d.get("Icon"):
            continue
        out[i] = (p, d)
    return out


# ---------- ícones ----------
def tema_tem(nome):
    for ext in ("svg", "svgz", "png"):
        for _ in TEMA.glob(f"*/*/{glob_esc(nome)}.{ext}"):
            return True
        for _ in TEMA.glob(f"*/{glob_esc(nome)}.{ext}"):
            return True
    return False


def glob_esc(s):
    return re.sub(r"([\[\]*?])", r"[\1]", s)


def tamanho_dir(p):
    if "scalable" in str(p):
        return 100000
    for parte in (p.parent.parent.name, p.parent.name):
        m = re.match(r"(\d+)(x\d+)?(@(\d))?$", parte)
        if m:
            return int(m.group(1)) * int(m.group(4) or 1)
    return 0


def achar_fonte(nome):
    if nome.startswith("/"):
        p = Path(nome)
        return p if p.is_file() else None
    cands = []
    for b in BASES_ICONES:
        for t in TEMAS_FONTE:
            td = b / t
            if not td.is_dir():
                continue
            for ext in ("svg", "svgz", "png"):
                cands += [(tamanho_dir(p), TEMAS_FONTE.index(t), p) for p in td.glob(f"*/apps/{glob_esc(nome)}.{ext}")]
                cands += [(tamanho_dir(p), TEMAS_FONTE.index(t), p) for p in td.glob(f"*/*/apps/{glob_esc(nome)}.{ext}")]
                cands += [(tamanho_dir(p), TEMAS_FONTE.index(t), p) for p in td.glob(f"apps/*/{glob_esc(nome)}.{ext}")]
    if cands:
        # hicolor primeiro; dentro dele o maior
        cands.sort(key=lambda c: (c[1], -c[0]))
        return cands[0][2]
    for pm in PIXMAPS:
        for ext in ("svg", "png", "xpm"):
            p = pm / f"{nome}.{ext}"
            if p.is_file():
                return p
    return None


def rasterizar(p, lado=N):
    with tempfile.TemporaryDirectory() as td:
        out = Path(td) / "r.png"
        cmd = [MAGICK, "-background", "none"]
        if p.suffix in (".svg", ".svgz"):
            cmd += ["-density", "1200"]
        cmd += [str(p) + "[0]", "-resize", f"{lado}x{lado}", "-gravity", "center",
                "-extent", f"{lado}x{lado}", f"PNG32:{out}"]
        subprocess.run(cmd, check=True, capture_output=True, timeout=60)
        return Image.open(out).convert("RGBA").copy()


_modelo = None


def modelo():
    """(ladrilho escuro vazio, máscara do ladrilho) a partir do ícone real do Mac."""
    global _modelo
    if _modelo:
        return _modelo
    # ladrilho pronto (vai no pack), assim funciona mesmo sem a pasta de referências do Mac
    pronto = Path(__file__).resolve().parent / "icons" / "ladrilho-mac.png"
    mpronto = pronto.with_name("ladrilho-mac-mascara.png")
    if pronto.exists() and mpronto.exists():
        _modelo = (Image.open(pronto).convert("RGBA").resize((N, N), Image.LANCZOS),
                   Image.open(mpronto).convert("L").resize((N, N), Image.NEAREST))
        return _modelo
    m = Image.open(MODELO).convert("RGBA").resize((N, N), Image.LANCZOS)
    a = m.getchannel("A")
    masc = a.point(lambda v: 255 if v >= 250 else 0)
    miolo = masc.filter(ImageFilter.MinFilter(17))      # tira ~8px da borda (filete do Mac fica)
    px = m.load()
    vazio = m.copy()
    vp = vazio.load()
    for y in range(N):
        escuros = [px[x, y][:3] for x in range(T0, T0 + TL, 4)
                   if px[x, y][3] == 255 and max(px[x, y][:3]) < 60]
        if not escuros:
            continue
        escuros.sort(key=sum)
        cor = escuros[len(escuros) // 2]
        for x in range(N):
            if miolo.getpixel((x, y)):
                vp[x, y] = cor + (255,)
    _modelo = (vazio, masc)
    return _modelo


def eh_ladrilho(img):
    a = img.getchannel("A")
    bb = a.point(lambda v: 255 if v > 128 else 0).getbbox()
    if not bb:
        return False, None
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    if not (0.92 <= w / h <= 1.08) or w < N * 0.6:
        return False, bb
    reg = a.crop(bb)
    cheios = sum(reg.histogram()[201:])
    return cheios / (w * h) > 0.86, bb


def _lum(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def _sat(c):
    mx, mn = max(c[:3]), min(c[:3])
    return 0 if mx == 0 else (mx - mn) / mx


def montar(fonte_img, ref_mac=False):
    """Formato combinado (macOS "Tom escuro"): ladrilho squircle 824/1024 (206/256), fundo escuro do Mac,
    símbolo colorido. Ícones já no tamanho do Mac (ex.: os reais do Mac) ficam como estão."""
    vazio, masc = modelo()
    if ref_mac:
        return fonte_img
    lad, bb = eh_ladrilho(fonte_img)
    if not lad:
        return _glifo_no_escuro(fonte_img, vazio)
    w = bb[2] - bb[0]
    if abs(w - TL) <= 12 and abs((bb[0] + bb[2]) / 2 - N / 2) <= 12:
        return fonte_img                      # já está no formato do Mac
    rec = fonte_img.crop(bb).resize((TL, TL), Image.LANCZOS)
    mrec = masc.crop((T0, T0, T0 + TL, T0 + TL))
    px = rec.load()
    # fundo estimado linha a linha (pega degradês verticais): mediana das laterais internas do ladrilho
    def amostra(y):
        cs = [px[x, y][:3] for x in list(range(int(TL * .07), int(TL * .12), 2)) + list(range(int(TL * .88), int(TL * .93), 2))
              if px[x, y][3] > 250]
        if len(cs) < 4:
            return None
        cs.sort(key=_lum)
        return cs[len(cs) // 2]
    linhas = [amostra(y) for y in range(TL)]
    validas = [i for i, c in enumerate(linhas) if c]
    if not validas:
        return _ladrilho_redimensionado(rec, vazio, masc)
    for y in range(TL):
        if not linhas[y]:
            linhas[y] = linhas[min(validas, key=lambda i: abs(i - y))]
    meio = sorted((linhas[i] for i in validas), key=_lum)[len(validas) // 2]
    fundo = meio
    if _lum(fundo) < 70:                      # já é escuro: só padroniza tamanho e formato
        return _ladrilho_redimensionado(rec, vazio, masc)
    alfa, total, brancos = _separar_simbolo(rec, linhas)
    # tira o filete/brilho da borda do ladrilho original (≈9% para dentro)
    alfa = ImageChops.multiply(alfa, _miolo_do_ladrilho(mrec))
    glifo = sum(alfa.histogram()[129:])
    if total == 0 or glifo / total > 0.55 or glifo / total < 0.01:
        return _ladrilho_redimensionado(rec, vazio, masc)   # não dá para separar com segurança
    camada = rec.copy()
    if brancos / max(1, glifo) > 0.6 and _sat(fundo) > 0.25:
        # símbolo branco/preto sobre cor de marca → símbolo na cor da marca (como no modo escuro do Mac)
        cor = tuple(min(255, int(v * 1.12 + 10)) for v in fundo)
        camada = Image.new("RGBA", (TL, TL), cor + (255,))
    camada.putalpha(alfa)
    out = vazio.copy()
    out.alpha_composite(camada, (T0, T0))
    return out


_miolo = None


def _miolo_do_ladrilho(mrec):
    """Máscara do ladrilho encolhida ~12% para dentro (mínimo numa janela de k×k). Calculada uma vez só:
    depende só do ladrilho do Mac. MinFilter(3) repetido k//2 vezes dá o mesmo resultado que MinFilter(k)
    (exato, conferido) em ~1/10 do tempo."""
    global _miolo
    if _miolo is None:
        k = int(TL * 0.12) | 1
        pad = Image.new("L", (TL + 2 * k, TL + 2 * k), 0)      # margem zerada: o filtro precisa "ver" fora do recorte
        pad.paste(mrec, (k, k))
        for _ in range(k // 2):
            pad = pad.filter(ImageFilter.MinFilter(3))
        _miolo = pad.crop((k, k, k + TL, k + TL))
    return _miolo


def _separar_simbolo(rec, linhas):
    """Alfa do símbolo = distância de cor até o fundo estimado da linha (rampa de 45 a 115).
    Feito com operações do Pillow na imagem inteira (antes era um laço por pixel em Python: ~7 s por ícone).
    Devolve (alfa, pixels visíveis, pixels do símbolo que são brancos/pretos)."""
    fundo = Image.new("RGB", (1, TL))
    fundo.putdata([tuple(c[:3]) for c in linhas])
    fundo = fundo.resize((TL, TL), Image.NEAREST)
    r, g, b, a = rec.split()
    R, G, B = fundo.split()
    im = dict(r=r, g=g, b=b, a=a, R=R, G=G, B=B)
    # distância euclidiana (float) → alfa inteiro (truncado, como int()) entre 0 e 255; pixel quase transparente = 0
    alfa = ImageMath.lambda_eval(lambda e: e["convert"](e["min"](e["max"](e["int"](
        (((e["float"](e["r"]) - e["R"]) ** 2 + (e["float"](e["g"]) - e["G"]) ** 2 + (e["float"](e["b"]) - e["B"]) ** 2) ** 0.5
         - 45) * 255 / 70), 0), 255) * (e["a"] >= 10), "L"), **im)
    total = sum(a.histogram()[10:])
    # símbolo monocromático: claro e pouco saturado, ou escuro e pouco saturado (saturação = (máx-mín)/máx;
    # máx = 0 conta como saturação 0). Nas contas, "ou" = max e "e" = multiplicação (imagens de 0 e 1).
    ev = ImageMath.lambda_eval
    mx = ev(lambda e: e["float"](e["max"](e["max"](e["r"], e["g"]), e["b"])), **im)
    mn = ev(lambda e: e["float"](e["min"](e["min"](e["r"], e["g"]), e["b"])), **im)
    lum = ev(lambda e: e["float"](e["r"]) * 0.2126 + e["float"](e["g"]) * 0.7152 + e["float"](e["b"]) * 0.0722, **im)
    def pouco_sat(t):
        return ev(lambda e: e["max"](e["mx"] == 0, e["mx"] - e["mn"] < e["mx"] * t), mx=mx, mn=mn)
    s18, s35 = pouco_sat(0.18), pouco_sat(0.35)
    mono = ev(lambda e: e["convert"](e["max"]((e["lum"] > 200) * e["s18"], (e["lum"] < 60) * e["s35"]) * (e["alfa"] > 0), "L"),
              lum=lum, s18=s18, s35=s35, alfa=alfa)
    brancos = mono.histogram()[1]
    return alfa, total, brancos


def _ladrilho_redimensionado(rec, vazio, masc):
    camada = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    camada.paste(rec, (T0, T0))
    camada.putalpha(ImageChops.multiply(camada.getchannel("A"), masc))
    out = vazio.copy()
    out.alpha_composite(camada)
    return out


def _glifo_no_escuro(fonte_img, vazio):
    bb = fonte_img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    g = fonte_img.crop(bb) if bb else fonte_img
    lim = int(TL * 0.70)
    esc = lim / max(g.size)
    g = g.resize((max(1, round(g.width * esc)), max(1, round(g.height * esc))), Image.LANCZOS)
    out = vazio.copy()
    out.alpha_composite(g, ((N - g.width) // 2, (N - g.height) // 2))
    return out


def svg_de(img, destino):
    import base64, io
    buf = io.BytesIO()
    img.resize((SAIDA, SAIDA), Image.LANCZOS).save(buf, "PNG", optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode()
    destino.write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        'width="256" height="256" viewBox="0 0 256 256">' + MARCA +
        f'<image width="256" height="256" xlink:href="data:image/png;base64,{b64}"/></svg>\n')


def ref_mac_para(d):
    if not REF.is_dir():
        return None
    nomes = {d.get("Name", "").lower()}
    for p in REF.glob("*.png"):
        if p.stem.lower() in nomes:
            return p
    return None


def gerar(app_id, d):
    """Devolve imagem 1024 pronta ou levanta erro."""
    ref = ref_mac_para(d)
    if ref:
        return montar(Image.open(ref).convert("RGBA").resize((N, N), Image.LANCZOS), ref_mac=True), f"Mac real ({ref.name})"
    fonte = achar_fonte(d["Icon"])
    if not fonte:
        raise FileNotFoundError(f"ícone '{d['Icon']}' não encontrado")
    img = rasterizar(fonte)
    lad, _ = eh_ladrilho(img)
    return montar(img), f"{'ladrilho' if lad else 'glifo'} de {fonte}"


def atualizar_kde():
    try:
        (HOME / ".cache/icon-cache.kcache").unlink()
    except FileNotFoundError:
        pass
    subprocess.run(["kbuildsycoca6"], capture_output=True)
    # avisa os apps KDE (Dock, menu) para recarregarem ícones
    subprocess.run(["dbus-send", "--session", "--type=signal", "/KIconLoader",
                    "org.kde.KIconLoader.iconChanged", "int32:0"], capture_output=True)


def avisar(titulo, corpo, icone):
    subprocess.run(["notify-send", "-a", "Ícones Mac", "-i", icone, titulo, corpo], capture_output=True)


def aplicar(app_id, p, d, e, notificar=True):
    nome = d["Icon"]
    icone_original = None
    if nome.startswith("/"):
        # AppImage, distrobox etc.: o ícone é um arquivo. Só dá para trocar se o .desktop for do usuário.
        if not (str(p).startswith(str(HOME)) and os.access(p, os.W_OK)):
            log(f"pulado {app_id}: Icon= é caminho absoluto num .desktop do sistema ({nome})")
            return False
        icone_original = nome
        nome = "mac-" + re.sub(r"[^A-Za-z0-9_.-]", "-", app_id)
    elif tema_tem(nome):
        return False
    img, origem = gerar(app_id, d)
    DESTINO.mkdir(parents=True, exist_ok=True)
    alvo = DESTINO / f"{nome}.svg"
    svg_de(img, alvo)
    if icone_original:
        txt = p.read_text(errors="replace")
        p.write_text(re.sub(r"^Icon=.*$", f"Icon={nome}", txt, count=1, flags=re.M))
    e["gerados"][app_id] = {"icone": nome, "arquivo": str(alvo), "origem": origem,
                            "quando": time.strftime("%Y-%m-%d %H:%M")}
    if icone_original:
        e["gerados"][app_id].update({"desktop": str(p), "icone_original": icone_original})
    log(f"gerado {app_id} -> {alvo.name} ({origem})")
    if notificar:
        avisar("Ícone estilo Mac criado", f"{d.get('Name', app_id)}\nReverter: icones-auto --reverter {app_id}", nome)
    return True


def nitidos(nomes):
    """Versões PNG nítidas (Lanczos) dos ícones, para o Dock não mostrar o PNG embutido serrilhado."""
    nomes = [n for n in nomes if n and not n.startswith("/")]
    script = Path(__file__).resolve().parent / "icones-nitidos.py"
    if nomes and script.exists():
        subprocess.run([sys.executable, "-I", str(script), *nomes], capture_output=True, timeout=600)


def main(argv):
    e = carregar_estado()
    apps = apps_visiveis()

    if argv[:1] == ["--base"]:
        e["vistos"] = list(apps)
        salvar_estado(e)
        print(f"{len(apps)} apps marcados como já vistos.")
        return

    if argv[:1] == ["--listar"]:
        for i, g in sorted(e["gerados"].items()):
            print(f"{i}: {g['icone']}.svg  [{g['origem']}]  {g['quando']}")
        return

    if argv[:1] in (["--reverter"], ["--reverter-todos"]):
        ids = list(e["gerados"]) if argv[0] == "--reverter-todos" else argv[1:]
        for i in ids:
            g = e["gerados"].pop(i, None)
            if not g:
                print(f"{i}: nada gerado")
                continue
            a = Path(g["arquivo"])
            guardado = TEMA / ".nitidos-svg" / a.name
            for x in (a, guardado):
                if x.is_file() and MARCA in x.read_text(errors="ignore")[:400]:
                    x.unlink()
            for png in list(TEMA.glob(f"apps/*/{glob_esc(g['icone'])}.png")) + list(TEMA.glob(f"apps@2x/*/{glob_esc(g['icone'])}.png")):
                png.unlink()
            if g.get("icone_original") and Path(g["desktop"]).is_file():
                dp = Path(g["desktop"])
                dp.write_text(re.sub(r"^Icon=.*$", "Icon=" + g["icone_original"], dp.read_text(errors="replace"), count=1, flags=re.M))
            print(f"{i}: revertido")
        salvar_estado(e)
        atualizar_kde()
        return

    if argv[:1] == ["--previa"]:
        out = Path(argv[1]); out.mkdir(parents=True, exist_ok=True)
        for i, (p, d) in sorted(apps.items()):
            if d["Icon"].startswith("/") or tema_tem(d["Icon"]):
                continue
            try:
                img, origem = gerar(i, d)
                img.resize((256, 256), Image.LANCZOS).save(out / f"{i}.png")
                print(f"{i}: {origem}")
            except Exception as ex:
                print(f"{i}: ERRO {ex}")
        return

    if argv[:1] == ["--aplicar"]:
        for i in argv[1:]:
            if i not in apps:
                print(f"{i}: app não encontrado"); continue
            p, d = apps[i]
            alvo = DESTINO / f"{d['Icon']}.svg"
            if alvo.is_file() and MARCA in alvo.read_text(errors="ignore")[:400]:
                alvo.unlink()      # refaz
            print(f"{i}: {'gerado' if aplicar(i, p, d, e, notificar=False) else 'tema já tem o ícone (ou Icon= absoluto)'}")
            e["vistos"].append(i)
        salvar_estado(e)
        nitidos([apps[i][1]["Icon"] for i in argv[1:] if i in apps])
        atualizar_kde()
        return

    # --todos: todos os apps atuais sem ícone no tema (instalação nova); depois segue no modo normal
    todos = argv[:1] == ["--todos"]
    # modo normal: só apps novos
    if not ESTADO.exists() and not todos:
        e["vistos"] = list(apps); salvar_estado(e)
        log("primeira execução: base criada"); return
    novos = list(apps) if todos else [i for i in apps if i not in set(e["vistos"])]
    mudou = False
    for i in novos:
        p, d = apps[i]
        try:
            mudou |= aplicar(i, p, d, e, notificar=not todos)
        except Exception as ex:
            log(f"erro {i}: {ex}")
        e["vistos"].append(i)
    salvar_estado(e)
    nitidos([e["gerados"].get(i, {}).get("icone") or apps[i][1]["Icon"] for i in novos])
    if mudou:
        atualizar_kde()


if __name__ == "__main__":
    main(sys.argv[1:])
