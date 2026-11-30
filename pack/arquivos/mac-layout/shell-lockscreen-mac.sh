#!/bin/bash
# Tela de bloqueio e alerta de sair estilo macOS.
# O Plasma lê a tela de bloqueio e o alerta de sair do pacote do shell (org.kde.plasma.desktop) e não
# aceita links para fora do pacote. Por isso existe em ~/.local/share uma CÓPIA do shell do sistema com
# só os NOSSOS arquivos por cima (lista abaixo); todo o resto vem do Plasma instalado.
#
# Perenidade: antes de entrar em uso, a cópia nova é TESTADA de verdade: a tela de bloqueio e o alerta de
# sair são abertos sem janela (QT_QPA_PLATFORM=offscreen) e o log é conferido. Se o nosso QML não
# carregar nesta versão do Plasma, fica a tela padrão do KDE e o motivo vai para shell-lockscreen.log.
# O teste só roda quando o Plasma ou os nossos arquivos mudam (assinatura em shell-lockscreen.estado);
# nos outros logins nada é refeito.
#
# Uso: shell-lockscreen-mac.sh [--agora | --testar | --remover]
#   (sem opção)  modo de login (~/.config/plasma-workspace/env/mac-lockscreen.sh): se algo mudou, tira a
#                cópia velha na hora (o Plasma sobe com o shell do sistema) e testa/aplica em segundo plano
#   --agora      testa e aplica já, esperando o resultado (instalador e aplicar-no-sistema.sh)
#   --testar     só testa e mostra o resultado, sem aplicar nada
#   --remover    volta à tela do KDE
L="$HOME/.local/share/mac-layout"
USR="$HOME/.local/share/plasma/shells/org.kde.plasma.desktop"
MAC="$L/lockscreen-mac"
MACOUT="$L/logout-mac"
LOG="$L/shell-lockscreen.log"
ESTADO="$L/shell-lockscreen.estado"
BASE="$L/base-shell.sha256"   # originais do Plasma em que os nossos arquivos se basearam (só referência)
# Só estes arquivos são nossos; os demais da tela de bloqueio/alerta de sair vêm do Plasma instalado.
NOSSOS_LOCK="LockScreenUi.qml MainBlock.qml"
NOSSOS_OUT="Logout.qml LogoutControls.qml MacButton.qml"
VERSAO=2

registrar() { echo "$(date '+%F %T') Plasma ${PV:-?}: $*" >> "$LOG"; }

if [ "$1" = "--remover" ]; then rm -rf "$USR"; rm -f "$ESTADO"; echo "tela de bloqueio original restaurada"; exit 0; fi

# Pacote do shell do sistema: procura nas pastas de dados do sistema (não só em /usr/share).
SYS=""
IFS=: read -ra dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
for d in "${dirs[@]}" /usr/share; do
  case "$d" in "$HOME"/*|"") continue ;; esac
  [ -f "$d/plasma/shells/org.kde.plasma.desktop/metadata.json" ] && { SYS="$d/plasma/shells/org.kde.plasma.desktop"; break; }
done
[ -n "$SYS" ] && [ -f "$MAC/LockScreenUi.qml" ] || exit 0
PV=$(plasmashell --version 2>/dev/null | awk '{print $2}')

# Programas do KDE ficam em pastas diferentes conforme a distro (Fedora/openSUSE: /usr/libexec;
# Arch: /usr/lib; Debian/Ubuntu: /usr/lib/<arquitetura>/libexec).
achar() {
  local d
  for d in /usr/libexec /usr/lib/libexec /usr/lib/*/libexec /usr/lib64/libexec /usr/lib /usr/local/libexec; do
    [ -x "$d/$1" ] && { echo "$d/$1"; return 0; }
  done
  return 1
}

assinatura() {
  { echo "v$VERSAO"
    (cd "$SYS" && find . -type f -print0 | sort -z | xargs -0 sha256sum)
    (cd "$MAC" && sha256sum $NOSSOS_LOCK 2>&1)
    (cd "$MACOUT" && sha256sum $NOSSOS_OUT 2>&1)
  } | sha256sum | cut -c1-64
}

# Monta a cópia em $1 (pasta que fará o papel de XDG_DATA_HOME no teste).
montar() {
  local c="$1/plasma/shells/org.kde.plasma.desktop" f
  mkdir -p "$1/plasma/shells" && cp -a "$SYS" "$c" || return 1
  for f in $NOSSOS_LOCK; do cp "$MAC/$f" "$c/contents/lockscreen/$f" || return 1; done
  if [ -f "$MACOUT/Logout.qml" ] && [ -d "$c/contents/logout" ]; then
    for f in $NOSSOS_OUT; do cp "$MACOUT/$f" "$c/contents/logout/$f" || return 1; done
  fi
}

# Abre o programa ($1) sem janela com a cópia de $2 e diz: ok | falhou: … | inconclusivo: …
# A falha é detectada pelas mensagens do próprio Plasma; "inconclusivo" = não deu para testar aqui.
abrir_sem_janela() {
  local prog="$1" base="$2" saida cod
  shift 2
  saida=$(cd "$HOME" && env XDG_DATA_HOME="$base" \
      XDG_DATA_DIRS="$HOME/.local/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" \
      QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 timeout 6 "$prog" "$@" 2>&1)
  cod=$?
  if grep -q -e "Failed to load lockscreen QML" -e "logout_greeter: QList(" <<< "$saida"; then
    # a causa costuma vir depois do sintoma ("Type X unavailable"): prefere a primeira linha que não é sintoma
    local erros
    erros=$(grep -oE '[A-Za-z]+\.qml:[0-9]+:[0-9]+: .*' <<< "$saida")
    echo "falhou: $( { grep -v -m1 'unavailable' <<< "$erros" || head -n1 <<< "$erros"; } | head -c 300)"
  elif [ "$cod" -ne 124 ]; then
    echo "inconclusivo: $(basename "$prog") fechou sozinho (código $cod): $(tail -n1 <<< "$saida" | head -c 200)"
  else
    echo ok
  fi
}

testar() {
  local g r
  g=$(achar kscreenlocker_greet) || { echo "inconclusivo: kscreenlocker_greet não encontrado"; return; }
  r=$(abrir_sem_janela "$g" "$1" --testing)
  [ "$r" = ok ] || { echo "tela de bloqueio: $r"; return; }
  if [ -d "$1/plasma/shells/org.kde.plasma.desktop/contents/logout" ]; then
    g=$(achar ksmserver-logout-greeter) || { echo "inconclusivo: ksmserver-logout-greeter não encontrado"; return; }
    r=$(abrir_sem_janela "$g" "$1" --windowed)
    [ "$r" = ok ] || { echo "alerta de sair: $r"; return; }
  fi
  echo ok
}

base_igual() { [ -f "$BASE" ] && (cd "$SYS/contents" && sha256sum -c --quiet "$BASE" >/dev/null 2>&1); }

# Marca os scripts de migração (contents/updates) da cópia como "já executados": eles já rodaram a
# partir do shell do sistema, e rodar de novo mexeria nas barras.
marcar_updates() {
python3 - "$SYS" "$USR" <<'PY'
import sys, os, subprocess
sysd, usrd = sys.argv[1], sys.argv[2]
cur = subprocess.run(["kreadconfig6", "--file", "plasmashellrc", "--group", "Updates", "--key", "performed"],
                     capture_output=True, text=True).stdout.strip()
done = [p for p in cur.split(",") if p]
add = []
for p in done:
    if p.startswith(sysd + "/"):
        q = usrd + p[len(sysd):]
        # o caminho pode aparecer como /home/... ou /var/home/... (no Bazzite /home é link)
        for v in {q, os.path.realpath(os.path.dirname(usrd)) + "/" + os.path.basename(usrd) + p[len(sysd):]}:
            if v not in done and v not in add:
                add.append(v)
if add:
    subprocess.run(["kwriteconfig6", "--file", "plasmashellrc", "--group", "Updates", "--key", "performed",
                    ",".join(done + add)])
PY
}

# Monta, testa e (se não for --testar) aplica. Escreve "ok" se a tela do Mac ficou valendo.
aplicar() {
  local modo="$1" r sig
  sig=$(assinatura)
  # T é global (não local): o trap de saída roda depois que a função acabou
  T=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/mac-lockscreen.XXXXXX") || return 1
  trap 'rm -rf "$T"' EXIT   # aplicar roda num subshell $(…) ou no fim do script
  montar "$T" || { registrar "não consegui montar a cópia do shell; tela do KDE mantida"; rm -rf "$USR"; echo "falhou: cópia"; return 1; }
  r=$(testar "$T")
  if [ "$modo" = testar ]; then echo "resultado: $r"; return 0; fi
  case "$r" in
    ok) ;;
    *inconclusivo:*)
      # Sem como testar aqui: só aplica se os originais do Plasma são os mesmos em que nos baseamos.
      if base_igual; then registrar "teste $r; originais iguais aos de base, aplicado mesmo assim"
      else registrar "teste $r e Plasma diferente do de base: tela de bloqueio/alerta de sair do KDE mantidos"
           rm -rf "$USR"; echo "$sig kde" > "$ESTADO"; echo "$r"; return 1; fi ;;
    *)  registrar "nosso QML não carrega ($r): tela de bloqueio/alerta de sair do KDE mantidos"
        rm -rf "$USR"; echo "$sig kde" > "$ESTADO"; echo "$r"; return 1 ;;
  esac
  rm -rf "$USR" && mkdir -p "$(dirname "$USR")" && mv "$T/plasma/shells/org.kde.plasma.desktop" "$USR" || {
    registrar "não consegui instalar a cópia do shell"; echo "falhou: instalar"; return 1; }
  marcar_updates
  echo "$sig mac" > "$ESTADO"
  base_igual || registrar "aviso: o Plasma mudou os originais desde a versão de base; o nosso QML carrega, mas confira se algo novo do KDE ficou de fora (compare com base-shell.sha256)"
  registrar "tela de bloqueio/alerta de sair do Mac aplicados (teste: $r)"
  echo ok
}

# Uma execução por vez (o login e o instalador podem coincidir).
if command -v flock >/dev/null; then exec 9>"$L/.shell-lockscreen.trava"; flock -w 30 9 || exit 0; fi

case "$1" in
  --testar) aplicar testar; exit 0 ;;
  --agora)  r=$(aplicar agora); echo "$r"; [ "$r" = ok ]; exit ;;
esac

# Modo de login: sem mudança, não faz nada.
read -r sig_ant res_ant < "$ESTADO" 2>/dev/null
if [ "$sig_ant" = "$(assinatura)" ]; then
  [ "$res_ant" = kde ] && exit 0
  [ -d "$USR" ] && exit 0
fi
# Algo mudou: a cópia velha sai já (o Plasma sobe com o shell do sistema, que é sempre seguro) e o teste
# roda em segundo plano para não atrasar o login; a tela do Mac vale a partir do próximo bloqueio.
rm -rf "$USR"
exec 9>&-
nohup "$0" --agora >/dev/null 2>&1 &
exit 0
