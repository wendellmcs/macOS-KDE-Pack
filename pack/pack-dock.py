#!/usr/bin/env python3
"""Ajusta a lista de apps do Dock em layout-mac.js: mantém só os apps que existem neste computador
(Finder/Dolphin, Apps, navegador, Ajustes e Terminal sempre que houver)."""
import os, re, sys, glob

js_path = sys.argv[1]
js = open(js_path).read()

home = os.path.expanduser("~")
dirs = [os.path.join(home, ".local/share/applications"),
        os.path.join(home, ".local/share/flatpak/exports/share/applications"),
        "/var/lib/flatpak/exports/share/applications", "/usr/local/share/applications", "/usr/share/applications"]

def existe(desktop):
    return any(os.path.exists(os.path.join(d, desktop)) for d in dirs)

# ordem desejada (como no Mac): Finder, Apps, navegadores, apps comuns, Ajustes, Terminal, editor
desejados = ["org.kde.dolphin.desktop", "mac-apps.desktop",
             "com.microsoft.Edge.desktop", "org.mozilla.firefox.desktop", "firefox.desktop",
             "com.google.Chrome.desktop", "org.chromium.Chromium.desktop", "com.brave.Browser.desktop",
             "steam.desktop", "com.valvesoftware.Steam.desktop",
             "systemsettings.desktop", "org.kde.konsole.desktop",
             "com.visualstudio.code.desktop", "code.desktop", "org.kde.kate.desktop"]
lista, viu_navegador = [], False
for d in desejados:
    if not existe(d):
        continue
    nav = d in ("com.microsoft.Edge.desktop", "org.mozilla.firefox.desktop", "firefox.desktop",
                "com.google.Chrome.desktop", "org.chromium.Chromium.desktop", "com.brave.Browser.desktop")
    if nav and len([x for x in lista if x in ("com.microsoft.Edge.desktop", "org.mozilla.firefox.desktop",
                    "firefox.desktop", "com.google.Chrome.desktop", "org.chromium.Chromium.desktop",
                    "com.brave.Browser.desktop")]) >= 2:
        continue
    if d in ("steam.desktop", "com.valvesoftware.Steam.desktop") and any("team" in x for x in lista):
        continue
    if d in ("code.desktop", "org.kde.kate.desktop") and any(x in lista for x in ("com.visualstudio.code.desktop", "code.desktop")):
        continue
    lista.append(d)

novo = "[\n" + ",\n".join(f'  "applications:{d}"' for d in lista) + ",\n]"
js = re.sub(r'tasks\.writeConfig\("launchers", \[.*?\]\);', f'tasks.writeConfig("launchers", {novo});', js, flags=re.S)
open(js_path, "w").write(js)
print("Dock:", ", ".join(x.replace(".desktop", "") for x in lista))
