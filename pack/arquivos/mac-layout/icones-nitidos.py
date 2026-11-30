#!/usr/bin/python3 -I
"""Ícones nítidos no Dock e nos menus.

Os ícones de app do tema MacOS-Like-Dark são SVGs com um PNG grande embutido. Ao reduzir para o
tamanho do Dock o KDE encolhe esse PNG sem suavização: fica serrilhado, com "pontinhos" claros nas
bordas. E, se o SVG existir, o KDE sempre prefere ele a qualquer PNG.
Por isso, para cada ícone usado pelos apps instalados:
  1. gera PNGs reduzidos com filtro Lanczos em todos os tamanhos (1x e 2x);
  2. guarda o SVG em <tema>/.nitidos-svg/ (fora do caminho do KDE) e refaz os apelidos
     (ex.: com.valvesoftware.Steam → steam) como links para os PNGs.

Uso:
  icones-nitidos.py --instalados     todos os apps instalados (+ ícones do Dock e da barra)
  icones-nitidos.py NOME [NOME...]   só estes (o icones-auto.py chama assim quando entra um app novo)
  icones-nitidos.py --reverter [NOME...]  devolve os SVGs e apaga os PNGs (todos, ou só estes)
"""
import json, re, shutil, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image

# ImageMagick 7 tem `magick`; o 6 (Debian/Ubuntu) só tem `convert`, com as mesmas opções usadas aqui
MAGICK = "magick" if shutil.which("magick") else "convert"

HOME = Path.home()
import os
TEMA = Path(os.environ.get("MAC_TEMA_ICONES", HOME / ".local/share/icons/MacOS-Like-Dark"))
SCAL = TEMA / "apps/scalable"
GUARDA = TEMA / ".nitidos-svg"                 # SVGs originais (para reverter e regerar)
REG = TEMA / ".nitidos.json"                   # {nome_real: [apelidos]}
INDEX = TEMA / "index.theme"
HICOLOR = HOME / ".local/share/icons/hicolor/scalable/apps"
# tamanho lógico -> tolerância (N±T). Ordem decrescente: o primeiro que servir é o maior, então só reduz.
TAM = {512: 255, 256: 112, 128: 15, 96: 16, 64: 15, 48: 7, 32: 8, 24: 1, 22: 1, 16: 3}
TAM2 = {256: 112, 128: 15, 96: 16, 64: 15, 48: 7, 32: 8, 24: 1, 22: 1, 16: 3}   # versões 2x (pixel = 2N)
EXTRAS = ["mac-launchpad", "mac-apple-logo"]
# símbolos da barra de menus (os widgets pintam como máscara): só nitidez, sem o ladrilho de app
SIMBOLOS = {"mac-apple-logo", "mac-spotlight", "mac-controlcenter-sf", "mac-controlcenter-symbolic"}


def preparar_tema():
    """index.theme: pastas de tamanho (Threshold) antes da scalable; apps@2x vira pasta própria."""
    t = INDEX.read_text()
    if "# icones-nitidos" not in t:
        bak = TEMA / "index.theme.antes-nitidos"
        if not bak.exists():
            shutil.copy2(INDEX, bak)
        t = re.sub(r"\n\[apps(@2x)?/\d+\]\n(?:[^\[\n].*\n?)*", "\n", t)

        def reord(m, chave, pref, tams):
            itens = [x for x in m.group(1).split(",") if x and not re.fullmatch(rf"{re.escape(pref)}/\d+", x)]
            return f"{chave}=" + ",".join([f"{pref}/{n}" for n in tams] + itens)
        t = re.sub(r"^Directories=(.*)$", lambda m: reord(m, "Directories", "apps", TAM), t, count=1, flags=re.M)
        t = re.sub(r"^ScaledDirectories=(.*)$", lambda m: reord(m, "ScaledDirectories", "apps@2x", TAM2), t, count=1, flags=re.M)
        sec = [f"[apps/{n}]\nSize={n}\nContext=Applications\nType=Threshold\nThreshold={th}\n" for n, th in TAM.items()]
        sec += [f"[apps@2x/{n}]\nSize={n}\nScale=2\nContext=Applications\nType=Threshold\nThreshold={th}\n" for n, th in TAM2.items()]
        # o KDE procura extensão por extensão em TODAS as pastas: com .svg primeiro, qualquer SVG de mesmo
        # nome (em actions/, preferences/...) vence o PNG nítido. Então PNG primeiro.
        t = re.sub(r"^KDE-Extensions=.*$", "KDE-Extensions=.png,.svg", t, flags=re.M)
        INDEX.write_text(t.rstrip() + "\n\n# icones-nitidos: PNGs reduzidos com Lanczos\n" + "\n".join(sec))
    a2 = TEMA / "apps@2x"
    if a2.is_symlink():
        a2.unlink(); a2.mkdir()
        for sub in ("scalable", "symbolic"):
            (a2 / sub).symlink_to(f"../apps/{sub}")
    for n in TAM:
        (TEMA / "apps" / str(n)).mkdir(parents=True, exist_ok=True)
    for n in TAM2:
        (a2 / str(n)).mkdir(parents=True, exist_ok=True)


def carregar():
    try:
        return json.loads(REG.read_text())
    except Exception:
        return {}


def apelidos_de(real):
    """Links em apps/scalable que apontam (direto ou não) para <real>.svg."""
    out = []
    for p in SCAL.iterdir():
        if p.is_symlink() and p.suffix == ".svg":
            try:
                if p.resolve() == (SCAL / f"{real}.svg").resolve():
                    out.append(p.stem)
            except OSError:
                pass
    return out


def nome_real(nome):
    for real, apelidos in carregar().items():       # apelidos já processados (o link saiu da scalable)
        if nome == real or nome in apelidos:
            return real
    p = SCAL / f"{nome}.svg"
    if p.is_symlink():
        r = p.resolve()
        if r.parent == SCAL.resolve():
            return r.stem
    return nome


def fonte(nome):
    for p in (SCAL / f"{nome}.svg", GUARDA / f"{nome}.svg", HICOLOR / f"{nome}.svg", HICOLOR / f"{nome}.png"):
        if p.exists() and not p.is_symlink():
            return p
    return None


_ia = None
def padronizar(img):
    """Formato combinado (ladrilho 206/256, Tom escuro), usando a mesma regra do icones-auto.py."""
    global _ia
    if _ia is None:
        import importlib.util
        spec = importlib.util.spec_from_file_location("icones_auto", Path(__file__).resolve().parent / "icones-auto.py")
        _ia = importlib.util.module_from_spec(spec); spec.loader.exec_module(_ia)
    return _ia.montar(img)


def render(p, lado=1024):
    with tempfile.TemporaryDirectory() as td:
        out = Path(td) / "r.png"
        cmd = [MAGICK, "-background", "none"]
        if p.suffix in (".svg", ".svgz"):
            cmd += ["-density", "1600"]
        cmd += [str(p) + "[0]", "-resize", f"{lado}x{lado}", "-gravity", "center", "-extent", f"{lado}x{lado}", f"PNG32:{out}"]
        subprocess.run(cmd, check=True, capture_output=True, timeout=120)
        return Image.open(out).convert("RGBA").copy()


def processar(nome, reg):
    real = nome_real(nome)
    src = fonte(real)
    if not src:
        return False
    no_tema = src.parent in (SCAL, GUARDA)
    big = render(src) if real in SIMBOLOS else padronizar(render(src))
    nomes = [real] + (apelidos_de(real) if no_tema else []) + reg.get(real, [])
    nomes = list(dict.fromkeys(nomes))
    for n in TAM:
        d = TEMA / "apps" / str(n)
        big.resize((n, n), Image.LANCZOS).save(d / f"{real}.png", optimize=True)
        for a in nomes[1:]:
            l = d / f"{a}.png"
            if l.is_symlink() or l.exists(): l.unlink()
            l.symlink_to(f"{real}.png")
    for n in TAM2:
        d = TEMA / "apps@2x" / str(n)
        big.resize((2 * n, 2 * n), Image.LANCZOS).save(d / f"{real}.png", optimize=True)
        for a in nomes[1:]:
            l = d / f"{a}.png"
            if l.is_symlink() or l.exists(): l.unlink()
            l.symlink_to(f"{real}.png")
    if no_tema:
        # tira o SVG (e os apelidos dele) do caminho do KDE, guardando para reverter
        GUARDA.mkdir(exist_ok=True)
        if src.parent == SCAL:
            shutil.move(str(src), GUARDA / f"{real}.svg")
        for a in nomes[1:]:
            l = SCAL / f"{a}.svg"
            if l.is_symlink(): l.unlink()
    reg[real] = nomes[1:]
    return True


def gerar(nomes):
    preparar_tema()
    reg = carregar()
    feitos = 0
    vistos = set()
    for nome in nomes:
        real = nome_real(nome)
        if real in vistos:
            continue
        vistos.add(real)
        try:
            feitos += processar(nome, reg)
        except Exception as ex:
            print(f"{nome}: erro {ex}", file=sys.stderr)
    REG.write_text(json.dumps(reg, indent=1))
    atualizar()
    return feitos


def atualizar():
    try: (HOME / ".cache/icon-cache.kcache").unlink()
    except FileNotFoundError: pass
    gc = TEMA / "icon-theme.cache"
    if shutil.which("gtk-update-icon-cache"):
        subprocess.run(["gtk-update-icon-cache", "-f", "-q", str(TEMA)], capture_output=True)
    elif gc.exists():
        gc.unlink()
    subprocess.run(["dbus-send", "--session", "--type=signal", "/KIconLoader",
                    "org.kde.KIconLoader.iconChanged", "int32:0"], capture_output=True)


def nomes_instalados():
    dirs = [HOME / ".local/share/applications", HOME / ".local/share/flatpak/exports/share/applications",
            Path("/var/lib/flatpak/exports/share/applications"), Path("/usr/local/share/applications"),
            Path("/usr/share/applications")]
    nomes = set(EXTRAS)
    for d in dirs:
        if not d.is_dir():
            continue
        for p in d.glob("*.desktop"):
            try:
                m = re.search(r"^Icon=(.+)$", p.read_text(errors="ignore"), re.M)
            except Exception:
                continue
            if m and not m.group(1).startswith("/"):
                nomes.add(m.group(1).strip())
    return sorted(nomes)


def reverter(so=None):
    reg = carregar()
    for real, apelidos in list(reg.items()):
        if so and real not in so and not set(apelidos) & set(so):
            continue
        reg.pop(real)
        for d in [TEMA / "apps" / str(n) for n in TAM] + [TEMA / "apps@2x" / str(n) for n in TAM2]:
            for a in [real] + apelidos:
                f = d / f"{a}.png"
                if f.is_symlink() or f.exists(): f.unlink()
        g = GUARDA / f"{real}.svg"
        if g.exists():
            shutil.move(str(g), SCAL / f"{real}.svg")
        for a in apelidos:
            l = SCAL / f"{a}.svg"
            if not l.exists() and not l.is_symlink():
                l.symlink_to(f"{real}.svg")
    if so:
        REG.write_text(json.dumps(reg, indent=1)); atualizar(); print("revertido:", " ".join(so)); return
    REG.unlink(missing_ok=True)
    bak = TEMA / "index.theme.antes-nitidos"
    if bak.exists():
        shutil.copy2(bak, INDEX)
    a2 = TEMA / "apps@2x"
    if a2.is_dir() and not a2.is_symlink():
        shutil.rmtree(a2); a2.symlink_to("apps")
    atualizar()
    print("revertido")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["--reverter"]:
        reverter(a[1:] or None)
    elif a[:1] == ["--instalados"]:
        print(f"{gerar(nomes_instalados())} ícones nítidos gerados")
    elif a:
        print(f"{gerar(a)} ícones nítidos gerados")
    else:
        print(__doc__)
