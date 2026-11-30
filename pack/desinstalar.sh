#!/bin/bash
# Desfaz o macOS-KDE-Pack: volta o backup feito pelo instalar.sh e remove as peças extras.
#   ./desinstalar.sh                 usa o último backup
#   ./desinstalar.sh <arquivo.tar.gz> usa um backup específico
set -u
BK="${1:-$(cat "$HOME/.macOS-KDE-ultimo-backup" 2>/dev/null)}"
[ -f "$BK" ] || { echo "Backup não encontrado. Informe: ./desinstalar.sh ~/macOS-KDE-backup-AAAAMMDD-HHMMSS.tar.gz"; exit 1; }
echo "Voltando o backup $BK ..."
read -rp "As barras e o visual voltam como estavam antes da instalação. Continuar? [s/N] " r
[[ "$r" =~ ^[sS] ]] || exit 0

# peças que o backup não "apaga" sozinho
rm -rf "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"         # tela de bloqueio / alerta de sair
rm -f  "$HOME/.local/share/mac-layout/shell-lockscreen.estado" "$HOME/.local/share/mac-layout/widgets.estado"
rm -f  "$HOME/.config/plasma-workspace/env/mac-lockscreen.sh" "$HOME/.config/plasma-workspace/env/mac-barras-titulo.sh" "$HOME/.config/plasma-workspace/env/mac-widgets.sh"
python3 -I "$HOME/.local/share/mac-layout/atalhos-mac.py" --reverter >/dev/null 2>&1   # atalhos do KDE de volta
bash "$HOME/.local/share/mac-layout/fontes-flatpak-mac.sh" --remover >/dev/null 2>&1      # apelidos de fonte nos Flatpak
rm -f "$HOME/.config/plasma-workspace/env/mac-fontes-flatpak.sh"
python3 -I "$HOME/.local/share/mac-layout/icones-nitidos.py" --reverter >/dev/null 2>&1
rm -f  "$HOME/.local/share/locale/pt_BR/LC_MESSAGES/kio6.mo" "$HOME/.local/share/locale/pt_BR/LC_MESSAGES/kxmlgui6.mo" "$HOME/.config/plasma-workspace/env/mac-traducoes.sh"
rm -f  "$HOME/.local/share/mime/packages/mac-pasta.xml"; update-mime-database "$HOME/.local/share/mime" >/dev/null 2>&1
systemctl --user disable --now icones-mac-auto.path mac-papel-dinamico.timer mac-flatpak-atualizar.timer >/dev/null 2>&1
rm -f "$HOME/.config/systemd/user/icones-mac-auto."{path,service} "$HOME/.config/systemd/user/mac-papel-dinamico."{timer,service} "$HOME/.config/systemd/user/mac-flatpak-atualizar."{timer,service}
rm -f "$HOME/.local/share/mac-layout/papel-dinamico.estado"
[ -f "$HOME/.local/share/user-places.xbel.antes-mac" ] && cp -f "$HOME/.local/share/user-places.xbel.antes-mac" "$HOME/.local/share/user-places.xbel"

kquitapp6 plasmashell >/dev/null 2>&1; sleep 2
tar -xzf "$BK" -C "$HOME"
(kstart plasmashell >/dev/null 2>&1 &)
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null
echo
echo "Feito. Saia da sessão e entre de novo."
echo "Temas, ícones, cursores e fontes adicionados continuam instalados (não atrapalham);"
echo "para apagá-los: ~/.local/share/{icons/MacOS-Like-Dark,icons/macOS-27-cursors,fonts/mac,sounds/macOS,mac-layout}"
echo "e os papéis de parede do Mac: ~/.local/share/wallpapers/mac-*."
echo "Apps instalados pelo passo opcional continuam; para ver: flatpak list --user --app"
