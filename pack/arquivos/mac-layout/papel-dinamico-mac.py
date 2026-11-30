#!/usr/bin/env python3
"""Papel de parede dinâmico do Big Sur, como no Mac: o quadro muda com a posição do sol.

Os 8 quadros e a tabela da Apple (solar-Big-Sur.json: altitude "a" e azimute "z" do sol -> quadro "i")
ficam em ~/.local/share/mac-layout/papel-dinamico/. A posição do sol vem da hora e de um lugar aproximado:
as coordenadas da cidade do fuso horário (tabela do próprio sistema, sem internet), ou as de
~/.config/mac-papel-dinamico.conf ("lat=-23.55" e "lon=-46.63", uma por linha).

Uso: papel-dinamico-mac.py            aplica o quadro de agora (o timer roda a cada 10 min)
     papel-dinamico-mac.py --ligar    liga o timer e aplica já (mesa e tela de bloqueio)
     papel-dinamico-mac.py --desligar desliga o timer e deixa o quadro escuro fixo
     papel-dinamico-mac.py --estado   mostra lugar, sol e quadro, sem mudar nada
Se a pessoa escolher outro papel de parede, o timer não sobrescreve (como no Mac); --ligar volta.
"""
import datetime, json, math, os, re, subprocess, sys
from pathlib import Path

HOME = Path.home()
DIR = HOME / ".local/share/mac-layout/papel-dinamico"
ESTADO = HOME / ".local/share/mac-layout/papel-dinamico.estado"
CONF = HOME / ".config/mac-papel-dinamico.conf"
APPLETS = HOME / ".config/plasma-org.kde.plasma.desktop-appletsrc"
LOCK = HOME / ".config/kscreenlockerrc"
TIMER = "mac-papel-dinamico.timer"


def lugar():
    """(lat, lon, origem): config do usuário, ou a cidade do fuso horário (zone1970.tab / zone.tab)."""
    if CONF.is_file():
        v = dict(re.findall(r"^\s*(lat|lon)\s*=\s*(-?[\d.]+)", CONF.read_text(), re.M))
        if "lat" in v and "lon" in v:
            return float(v["lat"]), float(v["lon"]), str(CONF)
    tz = os.environ.get("TZ", "").lstrip(":")
    if not tz:
        try:
            tz = os.path.realpath("/etc/localtime").split("zoneinfo/", 1)[1]
        except IndexError:
            tz = ""
    for tab in ("/usr/share/zoneinfo/zone1970.tab", "/usr/share/zoneinfo/zone.tab"):
        try:
            for linha in open(tab, encoding="utf-8"):
                c = linha.split("\t")
                if len(c) >= 3 and c[2].strip() == tz:
                    m = re.fullmatch(r"([+-])(\d{2})(\d{2})(\d{2})?([+-])(\d{3})(\d{2})(\d{2})?", c[1])
                    if m:
                        g = m.groups()
                        lat = (int(g[1]) + int(g[2]) / 60 + int(g[3] or 0) / 3600) * (1 if g[0] == "+" else -1)
                        lon = (int(g[5]) + int(g[6]) / 60 + int(g[7] or 0) / 3600) * (1 if g[4] == "+" else -1)
                        return lat, lon, f"fuso {tz}"
        except OSError:
            pass
    # sem fuso conhecido: longitude pela diferença de hora, latitude no equador
    off = datetime.datetime.now().astimezone().utcoffset().total_seconds() / 3600
    return 0.0, off * 15, "diferença de hora (aproximado)"


def sol(quando, lat, lon):
    """(altitude, azimute, manhã?) do sol; graus, azimute a partir do norte no sentido horário. Precisão ~1°."""
    n = quando.timestamp() / 86400 + 2440587.5 - 2451545.0
    L = (280.460 + 0.9856474 * n) % 360
    g = math.radians((357.528 + 0.9856003 * n) % 360)
    lam = math.radians(L + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g))
    eps = math.radians(23.439 - 0.0000004 * n)
    ra = math.atan2(math.cos(eps) * math.sin(lam), math.cos(lam))
    dec = math.asin(math.sin(eps) * math.sin(lam))
    gmst = (280.46061837 + 360.98564736629 * n) % 360
    ha = math.radians((gmst + lon) % 360) - ra
    fi = math.radians(lat)
    alt = math.asin(math.sin(fi) * math.sin(dec) + math.cos(fi) * math.cos(dec) * math.cos(ha))
    az = math.atan2(-math.sin(ha), math.tan(dec) * math.cos(fi) - math.sin(fi) * math.cos(ha))
    return math.degrees(alt), math.degrees(az) % 360, math.sin(ha) < 0   # ângulo horário negativo = antes do meio-dia solar


def quadro(alt, manha, tabela):
    """Quadro da tabela da Apple na mesma metade do dia (azimute < 180 = manhã) com a altitude mais próxima.
    Comparar só a altitude vale nos dois hemisférios: a tabela da Apple tem o nascer a nordeste
    (verão em Cupertino), e no Brasil o sol nasce a sudeste boa parte do ano."""
    metade = [p for p in tabela["si"] if (p["z"] < 180) == manha] or tabela["si"]
    return min(metade, key=lambda p: abs(p["a"] - alt))["i"]


def arquivo(i):
    return DIR / f"Big-Sur-{i:02d}.jpg"


def imagens_atuais():
    """(imagens da mesa, plugins da mesa, imagem da tela de bloqueio) como estão gravados agora."""
    mesa, plugins, bloq = [], [], ""
    if APPLETS.is_file():
        sec = ""
        for linha in APPLETS.read_text(errors="replace").splitlines():
            if linha.startswith("["):
                sec = linha
            elif linha.startswith("Image=") and sec.endswith("[Wallpaper][org.kde.image][General]"):
                mesa.append(linha[6:])
            elif linha.startswith("wallpaperplugin=") and re.fullmatch(r"\[Containments\]\[\d+\]", sec):
                plugins.append(linha.split("=", 1)[1])
    if LOCK.is_file():
        sec = ""
        for linha in LOCK.read_text(errors="replace").splitlines():
            if linha.startswith("["):
                sec = linha
            elif linha.startswith("Image=") and sec == "[Greeter][Wallpaper][org.kde.image][General]":
                bloq = linha[6:]
    return mesa, plugins, bloq


def nosso(url):
    return str(DIR) in url


def aplicar(i, forcar=False):
    img = arquivo(i)
    url = "file://" + str(img)
    mesa, plugins, bloq = imagens_atuais()
    feito = []
    # mesa: só se ainda é o nosso papel de parede (ou ao ligar)
    if forcar or (mesa and all(nosso(u) for u in mesa) and all(p == "org.kde.image" for p in plugins)):
        r = subprocess.run(["plasma-apply-wallpaperimage", str(img)], capture_output=True, text=True)
        if r.returncode != 0:
            return False, "mesa: " + (r.stderr.strip() or "plasma-apply-wallpaperimage falhou")
        feito.append("mesa")
    if forcar or nosso(bloq):
        for chave in ("Image", "PreviewImage"):
            subprocess.run(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Greeter", "--group", "Wallpaper",
                            "--group", "org.kde.image", "--group", "General", "--key", chave, url], check=False)
        subprocess.run(["kwriteconfig6", "--file", "kscreenlockerrc", "--group", "Greeter",
                        "--key", "WallpaperPlugin", "org.kde.image"], check=False)
        feito.append("tela de bloqueio")
    return True, ", ".join(feito) or "nada (outro papel de parede escolhido)"


def systemctl(*a):
    return subprocess.run(["systemctl", "--user", *a], capture_output=True, text=True).returncode == 0


def main():
    modo = sys.argv[1] if len(sys.argv) > 1 else ""
    tab_arq = DIR / "solar-Big-Sur.json"
    if not tab_arq.is_file():
        print(f"Faltam os quadros do Big Sur em {DIR}"); return 1
    tabela = json.loads(tab_arq.read_text())
    lat, lon, origem = lugar()
    alt, az, manha = sol(datetime.datetime.now(datetime.timezone.utc), lat, lon)
    i = quadro(alt, manha, tabela)

    if modo == "--estado":
        print(f"lugar: {lat:.2f}, {lon:.2f} ({origem})\nsol: altitude {alt:.1f}°, azimute {az:.1f}° ({'manhã' if manha else 'tarde/noite'})\n"
              f"quadro: {i} ({arquivo(i).name})\ntimer: {'ligado' if systemctl('is-active', '--quiet', TIMER) else 'desligado'}")
        return 0
    if modo == "--desligar":
        systemctl("disable", "--now", TIMER)
        ok, o = aplicar(tabela["ap"]["d"], forcar=True)
        ESTADO.unlink(missing_ok=True)
        print(f"Dinâmico desligado; quadro escuro fixo ({o})" if ok else o); return 0 if ok else 1
    forcar = modo == "--ligar"
    if forcar:
        systemctl("daemon-reload"); systemctl("enable", "--now", TIMER)
    if not forcar and ESTADO.is_file() and ESTADO.read_text().strip() == str(i):
        return 0   # mesmo quadro: nada a fazer
    ok, o = aplicar(i, forcar)
    if ok:
        ESTADO.write_text(f"{i}\n")
    print(f"Big Sur dinâmico: quadro {i} ({o})" if ok else o)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
