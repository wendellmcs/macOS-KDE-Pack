#!/usr/bin/env python3
"""Deixa a bandeja como no Mac e põe a lupa antes do relógio. Rodar com o plasmashell parado."""
import re, subprocess, sys
F = sys.argv[1]
SHOWN = "org.kde.plasma.networkmanagement,org.kde.plasma.battery,org.kde.plasma.volume"
HIDDEN = ("org.kde.kdeconnect,org.kde.plasma.vault,org.kde.kscreen,org.kde.plasma.clipboard,org.kde.plasma.dwellclicker,"
          "org.kde.plasma.keyboardindicator,org.kde.plasma.keyboardlayout,org.kde.plasma.manage-inputmethod,"
          "org.kde.plasma.printmanager,org.kde.plasma.weather,org.kde.plasma.brightness,org.kde.plasma.bluetooth,"
          "org.kde.plasma.notifications,org.kde.plasma.mediacontroller,steam,Steam")
ORDER = ["MARGEM", "org.mac.applemenu", "org.kde.plasma.kickoff", "com.github.antroids.application-title-bar", "org.kde.plasma.appmenu",
         "org.kde.plasma.panelspacer", "org.mac.apps", "org.mac.quicklook", "org.mac.forcequit", "org.kde.plasma.systemtray", "org.mac.spotlight", "org.mac.controlcenter",
         "org.mac.clock", "org.kde.plasma.notifications", "luisbocanegra.panel.colorizer"]

# lê seções: cabeçalho -> {chave: valor}
sections, cur = {}, None
for line in open(F).read().splitlines():
    if line.startswith("["):
        cur = line; sections.setdefault(cur, {})
    elif cur and "=" in line:
        k, v = line.split("=", 1); sections[cur][k] = v

def kw(groups, key, val=None, delete=False):
    cmd = ["kwriteconfig6", "--file", F]
    for g in groups: cmd += ["--group", g]
    cmd += ["--key", key] + (["--delete"] if delete else [val])
    subprocess.run(cmd, check=True)

applets = {}  # (containment, applet) -> plugin
for h, kv in sections.items():
    m = re.fullmatch(r"\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]", h)
    if m and "plugin" in kv: applets[(m.group(1), m.group(2))] = kv["plugin"]

for (c, a), plugin in applets.items():
    gen = ["Containments", c, "Applets", a, "General"]
    if plugin == "org.kde.plasma.systemtray":
        # como no Mac: sem área de ocultos (sem a seta). Só estes widgets ficam ativos; apps (Steam etc.) aparecem direto
        kw(gen, "extraItems", SHOWN + ",org.kde.plasma.bluetooth")
        kw(gen, "shownItems", SHOWN + ",org.kde.plasma.bluetooth"); kw(gen, "hiddenItems", "")
        kw(gen, "showAllItems", "true")
    elif sections.get(f"[Containments][{c}][Applets][{a}][General]", {}).get("hiddenItems"):
        kw(gen, "shownItems", delete=True); kw(gen, "hiddenItems", delete=True)  # limpeza de gravação errada

tops = {c for (c, a), p in applets.items() if p == "org.kde.plasma.appmenu"}
for c in tops:
    mine = sorted(((int(a), p) for (cc, a), p in applets.items() if cc == c))
    ids = {}
    spacers = [str(a) for a, p in mine if p == "org.kde.plasma.panelspacer"]
    for a, p in mine:
        if p != "org.kde.plasma.panelspacer": ids.setdefault(p, str(a))
    # o primeiro espaçador criado é a margem antes da maçã; o segundo é o elástico depois dos menus
    if len(spacers) >= 2: ids["MARGEM"], ids["org.kde.plasma.panelspacer"] = spacers[0], spacers[1]
    elif spacers: ids["org.kde.plasma.panelspacer"] = spacers[0]
    order = [ids[p] for p in ORDER if p in ids]
    kw(["Containments", c, "General"], "AppletOrder", ";".join(order))
# Dock: "janelas passam por baixo" (WindowsGoBelow = 3). É o modo do Mac: sempre visível e flutuando.
# (No modo sempre visível comum o Plasma desgruda o painel quando uma janela encosta.) O script do Plasma
# não aceita esse modo, por isso é gravado aqui, com o plasmashell parado.
docks = {c for (c, a), p in applets.items() if p == "org.kde.plasma.icontasks"}
for c in docks:
    subprocess.run(["kwriteconfig6", "--file", "plasmashellrc", "--group", "PlasmaViews", "--group", f"Panel {c}",
                    "--key", "panelVisibility", "3"], check=True)
print("bandeja ajustada:", sorted(tops), "| Dock por cima das janelas:", sorted(docks))
