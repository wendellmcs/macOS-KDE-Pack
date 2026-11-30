#!/bin/bash
# Recria a barra superior e o dock no estilo macOS (Golden Gate)
L="$HOME/.local/share/mac-layout"
F="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"

# Widgets que faltam ou que o conferir-widgets.sh reprovou: o layout-mac.js usa a alternativa do KDE
# (ou deixa de fora) e avisa; as barras são criadas mesmo assim.
for w in luisbocanegra.panel.colorizer com.github.antroids.application-title-bar org.mac.spotlight org.mac.clock; do
  [ -d "$HOME/.local/share/plasma/plasmoids/$w" ] || echo "Aviso: falta o widget $w (instale o macOS-KDE-Pack); usando a alternativa do KDE"
done

SCRIPT=$(python3 -I - "$L" <<'EOF'
import json, sys
L = sys.argv[1]
js = open(f"{L}/layout-mac.js").read()
# se o layout do Mac já está instalado, mantém os apps que a pessoa fixou no Dock
import re, os
try:
    t = open(os.path.expanduser("~/.config/plasma-org.kde.plasma.desktop-appletsrc")).read()
    if "org.mac.docktrash" in t:
        m = re.search(r"\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]\n(?:[^\[].*\n)*?plugin=org\.kde\.plasma\.icontasks", t)
        if m:
            g = re.search(r"\[Containments\]\[" + m.group(1) + r"\]\[Applets\]\[" + m.group(2) + r"\]\[Configuration\]\[General\]\n((?:[^\[].*\n)*)", t)
            l = re.search(r"^launchers=(.*)$", g.group(1), re.M) if g else None
            if l and l.group(1).strip():
                novos = json.dumps([x for x in l.group(1).split(",") if x])
                js = re.sub(r'tasks\.writeConfig\("launchers", \[.*?\]\);', 'tasks.writeConfig("launchers", ' + novos + ');', js, flags=re.S)
except Exception:
    pass
# widgets reprovados pelo conferir-widgets.sh (2ª linha de widgets.estado)
try:
    falhos = open(f"{L}/widgets.estado").read().split("\n")[1].split()
except (OSError, IndexError):
    falhos = []
js = js.replace("__FALHOS__", json.dumps(falhos))
js = js.replace("__COLORIZER_DOCK__", json.dumps(open(f"{L}/colorizer-dock.json").read()))
js = js.replace("__COLORIZER__", json.dumps(open(f"{L}/colorizer.json").read()))
print(js)
EOF
)
dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript string:"$SCRIPT" | tail -2
sleep 3

# Bandeja enxuta (como no Mac) e lupa antes do relógio
kquitapp6 plasmashell >/dev/null 2>&1; sleep 2
python3 -I "$L/ajustar-bandeja.py" "$F"
: <<'EOF'
import re, subprocess, sys
F = sys.argv[1]; t = open(F).read()
m = re.search(r'\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]\nplugin=org\.kde\.plasma\.systemtray', t) or \
    re.search(r'\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]\n(?:[^\[].*\n)*?plugin=org\.kde\.plasma\.systemtray', t)
if m:
    c, a = m.group(1), m.group(2)
    g = ["kwriteconfig6", "--file", F, "--group", "Containments", "--group", c, "--group", "Applets", "--group", a, "--group", "General"]
    subprocess.run(g + ["--key", "shownItems", "org.kde.plasma.networkmanagement,org.kde.plasma.battery,org.kde.plasma.volume"])
    subprocess.run(g + ["--key", "hiddenItems", "org.kde.kdeconnect,org.kde.plasma.vault,org.kde.kscreen,org.kde.plasma.clipboard,org.kde.plasma.dwellclicker,org.kde.plasma.keyboardindicator,org.kde.plasma.keyboardlayout,org.kde.plasma.manage-inputmethod,org.kde.plasma.printmanager,org.kde.plasma.weather,org.kde.plasma.brightness,org.kde.plasma.bluetooth,org.kde.plasma.notifications,org.kde.plasma.mediacontroller,steam,Steam"])
    # ordem: ... bandeja, lupa, relógio, colorizer
    t = open(F).read()
    blk = re.search(r'\[Containments\]\[' + c + r'\]\[General\]\n((?:[^\[].*\n)*)', t)
    ids = {}
    for am in re.finditer(r'\[Containments\]\[' + c + r'\]\[Applets\]\[(\d+)\]\n(?:[^\[].*\n)*?plugin=([^\n]+)', t):
        ids.setdefault(am.group(2), am.group(1))
    order = [ids[p] for p in ["org.kde.plasma.kickoff", "com.github.antroids.application-title-bar", "org.kde.plasma.appmenu",
             "org.kde.plasma.panelspacer", "org.kde.plasma.systemtray", "org.kde.plasma.icon", "org.kde.plasma.digitalclock",
             "luisbocanegra.panel.colorizer"] if p in ids]
    subprocess.run(["kwriteconfig6", "--file", F, "--group", "Containments", "--group", c, "--group", "General",
                    "--key", "AppletOrder", ";".join(order)])
EOF
(kstart plasmashell >/dev/null 2>&1 &)
echo "Barras recriadas."

# Remove atalhos "fantasmas" de widgets que não existem mais (evita conflito no Apps)
sleep 14
cur=$(dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
  string:'const a=[]; for (const p of panels()) for (const w of p.widgets()) a.push(w.id); print(a.join(" "))' | grep -oE '"[0-9 ]+"' | tr -d '"')
[ -n "$cur" ] && for n in $(grep -oE '^activate widget [0-9]+' "$HOME/.config/kglobalshortcutsrc" | awk '{print $3}'); do
  echo " $cur " | grep -q " $n " || dbus-send --session --print-reply --dest=org.kde.kglobalaccel /kglobalaccel \
    org.kde.KGlobalAccel.unregister string:plasmashell string:"activate widget $n" >/dev/null 2>&1
done
echo "Atalhos limpos."
