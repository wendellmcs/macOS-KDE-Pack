#!/bin/bash
# Passo opcional do macOS-KDE-Pack: apps essenciais de um computador novo, pelo Flathub.
# Nada é baixado sem confirmação. Instala só para o usuário (--user, sem senha de administrador);
# os apps se atualizam pelo atualizador do sistema (no Bazzite, o uupd, todo dia).
# Uso: ~/.local/share/mac-layout/apps-essenciais.sh
set -u
ok(){ printf '  \033[32m✓\033[0m %s\n' "$*"; }
aviso(){ printf '  \033[33m!\033[0m %s\n' "$*"; }

command -v flatpak >/dev/null || { aviso "Flatpak não está instalado: pulei os apps essenciais."; exit 0; }

# id do Flathub | nome | para quê | já conta como instalado se existir (ids Flatpak ou comandos)
APPS=(
  "org.libreoffice.LibreOffice|LibreOffice|escritório: texto, planilha e apresentação|libreoffice soffice"
  "org.kde.okular|Okular|ler e anotar PDF|okular"
  "com.github.jeromerobert.pdfarranger|PDF Arranger|juntar, separar e girar páginas de PDF|pdfarranger"
  "org.kde.kdenlive|Kdenlive|editar vídeo|kdenlive"
  "org.audacityteam.Audacity|Audacity|gravar e editar áudio|audacity org.tenacityaudio.Tenacity"
  "com.obsproject.Studio|OBS Studio|gravar a tela e transmitir|obs"
  "com.vscodium.codium|VSCodium|criar programas (editor de código)|codium code com.visualstudio.code"
)

tem() {   # $1 = id; $2 = alternativas
  local x
  for x in "$1" $2; do
    if [[ "$x" == *.*.* ]]; then flatpak info "$x" >/dev/null 2>&1 && return 0
    else command -v "$x" >/dev/null 2>&1 && return 0; fi
  done
  return 1
}

echo
echo "  Apps essenciais (opcional), do Flathub:"
faltam=()
for a in "${APPS[@]}"; do
  IFS='|' read -r id nome para alt <<<"$a"
  if flatpak info "$id" >/dev/null 2>&1; then ok "$nome já instalado"
  elif tem "$id" "$alt"; then ok "$nome: já há um equivalente instalado"
  else faltam+=("$a"); fi
done
[ ${#faltam[@]} -gt 0 ] || { ok "Todos os apps essenciais já estão instalados."; exit 0; }

read -rp "  Ver os que faltam e escolher? (baixa só a lista do Flathub) [s/N] " r
[[ "$r" =~ ^[sS] ]] || exit 0

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 ||
  { aviso "Não consegui acessar o Flathub (sem internet?). Rode de novo depois: $0"; exit 0; }

echo "  Conferindo os tamanhos…"
i=0
for a in "${faltam[@]}"; do
  IFS='|' read -r id nome para alt <<<"$a"; i=$((i + 1))
  t=$(LANG=C LC_ALL=C timeout 30 flatpak remote-info --user flathub "$id" 2>/dev/null | sed -n 's/^ *Download Size: *//p')
  printf '   %d) %-13s %9s  %s\n' "$i" "$nome" "${t:-?}" "$para"
done
echo "   (a primeira instalação de cada tipo de app também baixa uma base compartilhada, de 200 MB a 1 GB)"
read -rp "  Instalar quais? (números separados por espaço, t = todos, Enter = nenhum) " esc
[ -n "$esc" ] || exit 0
ids=()
if [[ "$esc" =~ ^[tT] ]]; then
  for a in "${faltam[@]}"; do ids+=("${a%%|*}"); done
else
  for n in $esc; do
    [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le ${#faltam[@]} ] && ids+=("${faltam[$((n - 1))]%%|*}")
  done
fi
[ ${#ids[@]} -gt 0 ] || { aviso "Nenhum número válido; nada instalado."; exit 0; }

echo "  Vou rodar: flatpak install --user flathub ${ids[*]}"
if flatpak install --user -y --noninteractive flathub "${ids[@]}"; then
  ok "Instalados (ícones no formato do Mac chegam sozinhos; não entram no Dock para ele não lotar)."
else
  aviso "Algum app não foi instalado. Tente de novo depois: $0"
fi

# ArtCraft: experimental, repositório de terceiros
echo
echo "  ArtCraft (getartcraft.com) — EXPERIMENTAL: apps em fase alfa (escritório, PDF, vídeo, áudio, criar apps),"
echo "  vários com IA generativa que pede conta e créditos. Vem do repositório Flatpak da própria empresa"
echo "  (artcraft-oci), não do Flathub; atualizações automáticas podem mudar ou quebrar coisas."
read -rp "  Instalar o ArtCraft Launcher? [s/N] " r
if [[ "$r" =~ ^[sS] ]]; then
  if flatpak remote-add --user --if-not-exists artcraft-oci https://getartcraft.com/artcraft-oci.flatpakrepo &&
     flatpak install --user -y --noninteractive artcraft-oci ai.storyteller.artcraft-launcher; then
    ok "ArtCraft Launcher instalado."
    echo "     Fixar a versão:  flatpak mask --user ai.storyteller.artcraft-launcher"
    echo "     Remover:         flatpak uninstall --user ai.storyteller.artcraft-launcher && flatpak remote-delete --user artcraft-oci"
  else
    aviso "Não consegui instalar o ArtCraft."
  fi
fi

# atualização: no Bazzite/Aurora o uupd já atualiza os Flatpaks de usuário todo dia
if command -v uupd >/dev/null; then
  ok "Atualizações: o atualizador do sistema (uupd) cuida dos apps todo dia."
elif [ ! -f "$HOME/.config/systemd/user/mac-flatpak-atualizar.timer" ]; then
  echo "  Neste sistema os apps Flatpak de usuário só se atualizam quando você abre o Discover (ou roda flatpak update)."
  read -rp "  Atualizar sozinho uma vez por dia? [s/N] " r
  if [[ "$r" =~ ^[sS] ]]; then
    D="$HOME/.config/systemd/user"; mkdir -p "$D"
    printf '[Unit]\nDescription=Atualiza os apps Flatpak do usuário (macOS-KDE-Pack)\n\n[Service]\nType=oneshot\nExecStart=/usr/bin/env flatpak update --user -y --noninteractive\n' > "$D/mac-flatpak-atualizar.service"
    printf '[Unit]\nDescription=Atualiza os apps Flatpak do usuário uma vez por dia (macOS-KDE-Pack)\n\n[Timer]\nOnCalendar=daily\nPersistent=true\nRandomizedDelaySec=1h\n\n[Install]\nWantedBy=timers.target\n' > "$D/mac-flatpak-atualizar.timer"
    systemctl --user daemon-reload && systemctl --user enable --now mac-flatpak-atualizar.timer >/dev/null 2>&1 &&
      ok "Atualização diária ligada (desligar: systemctl --user disable --now mac-flatpak-atualizar.timer)"
  fi
fi
exit 0
