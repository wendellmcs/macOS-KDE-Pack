#!/usr/bin/python3 -I
"""Botões vermelho/amarelo/verde à esquerda em TODOS os apps.

Apps KDE e GTK já seguem a moldura do KDE (botões à esquerda). Os baseados em Chromium/Electron
(Edge, Chrome, Brave, Chromium, VS Code, VSCodium…) desenham a própria barra com os botões à direita;
aqui ligamos neles a "barra de título do sistema" (a do KDE). Roda a cada login (antes de abrir apps)
e na instalação. Só mexe em app que não está aberto.
"""
import json, os, subprocess
from pathlib import Path

H = Path.home()
CHROMIUM = [  # pastas de perfil (nativo e Flatpak)
    ".config/microsoft-edge", ".config/microsoft-edge-beta", ".config/google-chrome", ".config/chromium",
    ".config/BraveSoftware/Brave-Browser", ".config/vivaldi",
    ".var/app/com.microsoft.Edge/config/microsoft-edge", ".var/app/com.google.Chrome/config/google-chrome",
    ".var/app/com.google.ChromeDev/config/google-chrome-unstable", ".var/app/org.chromium.Chromium/config/chromium",
    ".var/app/io.github.ungoogled_software.ungoogled_chromium/config/chromium",
    ".var/app/com.brave.Browser/config/BraveSoftware/Brave-Browser", ".var/app/com.vivaldi.Vivaldi/config/vivaldi",
]
VSCODE = [
    ".config/Code/User", ".config/VSCodium/User", ".config/Code - OSS/User",
    ".var/app/com.visualstudio.code/config/Code/User", ".var/app/com.vscodium.codium/config/VSCodium/User",
]


def aberto(trecho):
    r = subprocess.run(["pgrep", "-f", trecho], capture_output=True, text=True)
    return bool(r.stdout.strip())


def chromium():
    for base in CHROMIUM:
        b = H / base
        if not b.is_dir() or aberto(b.name):
            continue
        for pref in list(b.glob("*/Preferences")):
            if not (pref.parent.name == "Default" or pref.parent.name.startswith("Profile")):
                continue
            try:
                d = json.loads(pref.read_text())
            except Exception:
                continue
            if d.get("browser", {}).get("custom_chrome_frame") is False:
                continue
            d.setdefault("browser", {})["custom_chrome_frame"] = False
            pref.write_text(json.dumps(d, separators=(",", ":")))
            print("barra do sistema:", pref)


def vscode():
    for base in VSCODE:
        u = H / base
        if not u.parent.is_dir():
            continue
        f = u / "settings.json"
        try:
            d = json.loads(f.read_text()) if f.exists() else {}
        except Exception:
            continue      # settings.json com comentários: não mexe
        if d.get("window.titleBarStyle") == "native":
            continue
        d["window.titleBarStyle"] = "native"
        d["window.customTitleBarVisibility"] = "never"
        u.mkdir(parents=True, exist_ok=True)
        f.write_text(json.dumps(d, indent=2))
        print("barra nativa:", f)


if __name__ == "__main__":
    chromium()
    vscode()
