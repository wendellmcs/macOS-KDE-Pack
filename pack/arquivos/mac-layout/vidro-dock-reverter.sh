#!/bin/bash
# Volta o fundo nativo do painel ao original do tema WhiteSur Liquid
W="$HOME/.local/share/plasma/desktoptheme/WhiteSurLiquid-dark/widgets"
cp "$W/panel-background.svgz.orig" "$W/panel-background.svgz"; rm -f ~/.cache/plasma_theme_WhiteSurLiquid-dark*.kcache
kquitapp6 plasmashell; kstart plasmashell >/dev/null 2>&1 &
