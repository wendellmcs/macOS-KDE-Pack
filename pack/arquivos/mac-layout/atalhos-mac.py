#!/usr/bin/python3 -I
"""Atalhos do macOS no KDE (⌘ = Meta). Acrescenta os atalhos do Mac SEM tirar os do KDE.
Mac → KDE:
  ⌃↑ Mission Control → Ctrl+↑      ⌃↓ janelas do app → Ctrl+↓
  ⌘Q fechar → Meta+Q               ⌘M/⌘H minimizar → Meta+M / Meta+H
  ⌃⌘F tela cheia → Meta+Ctrl+F     ⌃⌘Q bloquear → Meta+Ctrl+Q    ⇧⌘Q sair → Meta+Shift+Q
  ⌘⇧3 tela inteira → Meta+Shift+3  ⌘⇧4 seleção → Meta+Shift+4   ⌘⇧5 captura → Meta+Shift+5
  ⌃⌘Espaço emojis → Meta+Ctrl+Espaço
Não usa Ctrl+←/→ (no Linux isso pula palavras ao digitar).
Uso: atalhos-mac.py  |  atalhos-mac.py --reverter (volta os padrões do KDE nessas ações)
"""
import subprocess, sys

META, CTRL, SHIFT, ALT = 0x10000000, 0x04000000, 0x02000000, 0x08000000
K = {"Up": 0x01000013, "Down": 0x01000015, "PgDown": 0x01000017, "F4": 0x01000033, "F7": 0x01000036,
     "Esc": 0x01000000, "Space": 0x20, "Q": 0x51, "M": 0x4D, "H": 0x48, "F": 0x46, "L": 0x4C, "W": 0x57,
     "3": 0x33, "4": 0x34, "5": 0x35, "#": 0x23, "$": 0x24, "%": 0x25, "Print": 0x01000009, "Period": 0x2E,
     "Screensaver": 0x010000BA, "Del": 0x01000007}

def k(*parts):
    v = 0
    for p in parts:
        v |= {"Meta": META, "Ctrl": CTRL, "Shift": SHIFT, "Alt": ALT}.get(p, 0) or K[p]
    return v

# (componente, ação, nome do componente, nome da ação, [atalhos Mac+], [padrão KDE])
ACOES = [
    ("kwin", "Overview", "KWin", "Overview", [k("Meta", "W"), k("Ctrl", "Up")], [k("Meta", "W")]),
    ("kwin", "ExposeClass", "KWin", "ExposeClass", [k("Ctrl", "Down"), k("Meta", "F7")], [k("Ctrl", "F7"), k("Meta", "F7")]),
    ("kwin", "Window Close", "KWin", "Window Close", [k("Alt", "F4"), k("Meta", "Q")], [k("Alt", "F4")]),
    ("kwin", "Window Minimize", "KWin", "Window Minimize", [k("Meta", "M"), k("Meta", "H"), k("Meta", "PgDown")], [k("Meta", "PgDown")]),
    ("kwin", "Window Fullscreen", "KWin", "Window Fullscreen", [k("Meta", "Ctrl", "F")], []),
    ("ksmserver", "Log Out", "ksmserver", "Log Out", [k("Ctrl", "Alt", "Del"), k("Meta", "Shift", "Q")], [k("Ctrl", "Alt", "Del")]),
    ("ksmserver", "Lock Session", "ksmserver", "Lock Session", [k("Meta", "L"), k("Meta", "Ctrl", "Q"), k("Screensaver")], [k("Screensaver"), k("Meta", "L")]),
    # no teclado ABNT2, Shift+3 vira "#": registra as duas formas
    ("org.kde.spectacle.desktop", "FullScreenScreenShot", "Spectacle", "FullScreenScreenShot",
     [k("Meta", "Shift", "3"), k("Meta", "#"), k("Shift", "Print")], [k("Shift", "Print")]),
    ("org.kde.spectacle.desktop", "RectangularRegionScreenShot", "Spectacle", "RectangularRegionScreenShot",
     [k("Meta", "Shift", "4"), k("Meta", "$"), k("Meta", "Shift", "Print")], [k("Meta", "Shift", "Print")]),
    ("org.kde.spectacle.desktop", "_launch", "Spectacle", "Spectacle",
     [k("Meta", "Shift", "5"), k("Meta", "%"), k("Print")], [k("Print")]),
    ("org.kde.plasma.emojier.desktop", "_launch", "Emojier", "Emojier",
     [k("Meta", "Period"), k("Meta", "Ctrl", "Space")], [k("Meta", "Period")]),
    # Meta+Q era o seletor de atividades: passa a fechar (como ⌘Q)
    ("plasmashell", "manage activities", "plasmashell", "manage activities", [], [k("Meta", "Q")]),
]


def set_atalho(comp, acao, cnome, anome, teclas):
    lst = "[" + ", ".join(str(t) for t in teclas) + "]" if teclas else "@ai []"
    r = subprocess.run(["gdbus", "call", "--session", "--dest", "org.kde.kglobalaccel", "--object-path", "/kglobalaccel",
                        "--method", "org.kde.KGlobalAccel.setForeignShortcut",
                        f"['{comp}', '{acao}', '{cnome}', '{anome}']", lst], capture_output=True, text=True)
    print(("ok   " if r.returncode == 0 else "ERRO ") + f"{comp} / {acao}" + ("" if r.returncode == 0 else " " + r.stderr.strip()))


if __name__ == "__main__":
    reverter = sys.argv[1:2] == ["--reverter"]
    # primeiro libera o Meta+Q
    ordem = sorted(ACOES, key=lambda a: a[1] != "manage activities") if not reverter else ACOES
    for comp, acao, cn, an, mac, padrao in ordem:
        set_atalho(comp, acao, cn, an, padrao if reverter else mac)
