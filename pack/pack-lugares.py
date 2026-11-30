#!/usr/bin/env python3
"""Barra lateral do Dolphin como a do Finder:
   Favoritos: Aplicativos, Projetos (se existir), Mesa, Documentos, Downloads, <usuário>, Macintosh HD
   Localizações: (discos externos aparecem aqui) · Rede · Recentes
O arquivo anterior fica salvo como user-places.xbel.antes-mac."""
import os, shutil, subprocess, getpass
from urllib.parse import quote

home = os.path.expanduser("~")
dst = os.path.join(home, ".local/share/user-places.xbel")
if os.path.exists(dst) and not os.path.exists(dst + ".antes-mac"):
    shutil.copy2(dst, dst + ".antes-mac")

def xdg(name, fallback):
    try:
        p = subprocess.run(["xdg-user-dir", name], capture_output=True, text=True).stdout.strip()
        if p and p != home:
            return p
    except Exception:
        pass
    return os.path.join(home, fallback)

def url(p):
    return "file://" + quote(p)

itens = [("applications:/", "Aplicativos", "applications-all", True)]
proj = os.path.join(home, "Projetos")
if os.path.isdir(proj):
    itens.append((url(proj), "Projetos", "folder-development", True))
itens += [
    (url(xdg("DESKTOP", "Desktop")), "Mesa", "user-desktop", True),
    (url(xdg("DOCUMENTS", "Documents")), "Documentos", "folder-documents", True),
    (url(xdg("DOWNLOAD", "Downloads")), "Downloads", "folder-downloads", True),
    (url(home), getpass.getuser(), "user-home", True),
    ("file:///", "Macintosh HD", "drive-harddisk", True),
    (url(xdg("MUSIC", "Music")), "Músicas", "folder-music", False),
    (url(xdg("PICTURES", "Pictures")), "Imagens", "folder-pictures", False),
    (url(xdg("VIDEOS", "Videos")), "Vídeos", "folder-videos", False),
    ("trash:/", "Lixeira", "user-trash", False),
    ("remote:/", "Rede", "folder-network", True),
    ("recentlyused:/files", "Recentes", "document-open-recent", True),
    ("recentlyused:/locations", "Locais recentes", "folder-open-recent", False),
]

out = ['<?xml version="1.0" encoding="UTF-8"?>', '<!DOCTYPE xbel>',
       '<xbel xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" '
       'xmlns:kdepriv="http://www.kde.org/kdepriv" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">',
       ' <info>', '  <metadata owner="http://www.kde.org">', '   <kde_places_version>4</kde_places_version>',
       '   <GroupState-Places-IsHidden>false</GroupState-Places-IsHidden>',
       '   <GroupState-Remote-IsHidden>false</GroupState-Remote-IsHidden>',
       '   <GroupState-Devices-IsHidden>false</GroupState-Devices-IsHidden>',
       '   <GroupState-RemovableDevices-IsHidden>false</GroupState-RemovableDevices-IsHidden>',
       '   <GroupState-Tags-IsHidden>true</GroupState-Tags-IsHidden>',
       '   <GroupState-SearchFor-IsHidden>true</GroupState-SearchFor-IsHidden>',
       '   <withRecentlyUsed>true</withRecentlyUsed>', '   <withBaloo>true</withBaloo>',
       '  </metadata>', ' </info>']
for i, (href, title, icon, show) in enumerate(itens):
    out += [f' <bookmark href="{href}">', f'  <title>{title}</title>', '  <info>',
            '   <metadata owner="http://freedesktop.org">', f'    <bookmark:icon name="{icon}"/>', '   </metadata>',
            '   <metadata owner="http://www.kde.org">', f'    <ID>macpack/{i}</ID>']
    if not show:
        out.append('    <IsHidden>true</IsHidden>')
    out += ['   </metadata>', '  </info>', ' </bookmark>']

# esconde o disco do sistema (o "Macintosh HD" acima já aponta para /)
try:
    lsblk = subprocess.run(["findmnt", "-no", "SOURCE", "/var/home"], capture_output=True, text=True).stdout.strip() \
        or subprocess.run(["findmnt", "-no", "SOURCE", "/"], capture_output=True, text=True).stdout.strip()
    dev = os.path.basename(lsblk.split("[")[0]) if lsblk.startswith("/dev/") else ""
    if dev:
        out += [' <separator>', '  <info>', '   <metadata owner="http://www.kde.org">',
                f'    <UDI>/org/freedesktop/UDisks2/block_devices/{dev}</UDI>',
                '    <isSystemItem>true</isSystemItem>', '    <IsHidden>true</IsHidden>',
                '   </metadata>', '  </info>', ' </separator>']
except Exception:
    pass
out.append('</xbel>')
open(dst, "w").write("\n".join(out) + "\n")
