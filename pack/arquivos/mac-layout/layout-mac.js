// Layout estilo macOS: barra superior (menu global) + dock. Recria as duas barras.

// Perenidade: tudo é conferido ANTES de apagar as barras atuais. Um widget que não existe nesta
// instalação, ou que o conferir-widgets.sh reprovou (lista __FALHOS__, preenchida pelo restaurar-barras.sh),
// dá lugar à alternativa do KDE ou fica de fora — a barra nunca deixa de ser criada por causa dele.
const falhos = typeof __FALHOS__ === "undefined" ? [] : __FALHOS__;
const conhecidos = typeof knownWidgetTypes === "undefined" ? null : knownWidgetTypes;
const existe = t => (conhecidos === null || conhecidos.indexOf(t) >= 0) && falhos.indexOf(t) < 0;
const avisos = [];
for (const t of ["org.kde.plasma.icontasks", "org.kde.plasma.systemtray", "org.kde.plasma.panelspacer"])
  if (!existe(t)) throw new Error("falta o widget " + t + " do próprio KDE: barras mantidas como estavam");

function add(painel, tipo, alternativa) {
  let t = tipo;
  if (!existe(t)) {
    t = alternativa && existe(alternativa) ? alternativa : null;
    avisos.push(tipo + (t ? " -> " + t : " (ficou de fora)"));
  }
  return t ? painel.addWidget(t) : null;
}
function conf(w, grupo, valores) {
  if (!w) return;
  w.currentConfigGroup = grupo;
  for (const k in valores) w.writeConfig(k, valores[k]);
}

for (const p of panels()) p.remove();

// ---------- Barra superior ----------
const top = new Panel;
top.location = "top";
top.height = 30;
top.floating = false;

// margem antes da maçã (como no Mac)
conf(add(top, "org.kde.plasma.panelspacer"), ["General"], {expanding: false, length: 8});

// menu da maçã (como no Mac): Sobre, Ajustes, App Store, Recentes, Forçar Encerrar, Repousar/Reiniciar/Desligar, Bloquear, Sair
conf(add(top, "org.mac.applemenu", "org.kde.plasma.kickoff"), ["Shortcuts"], {global: "Alt+F1"});

conf(add(top, "com.github.antroids.application-title-bar"), ["Appearance"], {
  widgetElements: ["windowTitle"],
  windowTitleSource: 0,
  windowTitleFontBold: true,
  windowTitleHideEmpty: true,
  windowTitleUndefined: "Finder",
  windowTitleMarginsLeft: 12,
  windowTitleMarginsRight: 10,
  widgetFillWidth: false,
});

add(top, "org.kde.plasma.appmenu");
add(top, "org.kde.plasma.panelspacer");

// grade de apps (aberta pelo "Apps" do dock via Ctrl+Meta+L); ícone invisível
conf(add(top, "org.mac.apps", "org.kde.plasma.kickerdash"), ["Shortcuts"], {global: "Ctrl+Meta+L"});
// Visualização rápida do Dolphin (Ctrl+Espaço); ícone invisível
conf(add(top, "org.mac.quicklook"), ["Shortcuts"], {global: "Ctrl+Space"});
// Forçar Encerrar (Alt+Meta+Esc = ⌥⌘Esc); ícone invisível
conf(add(top, "org.mac.forcequit"), ["Shortcuts"], {global: "Alt+Meta+Esc"});
add(top, "org.kde.plasma.systemtray");

conf(add(top, "org.mac.spotlight"), ["Shortcuts"], {global: "Meta+Space"});

conf(add(top, "org.mac.controlcenter"), ["General"], {mainIconName: "mac-controlcenter-symbolic", mainIconHeight: 18});

add(top, "org.mac.clock", "org.kde.plasma.digitalclock");

// notificações fora da bandeja (mantém os avisos funcionando) e escondidas, como no Mac
const notif = add(top, "org.kde.plasma.notifications");
conf(notif, ["Shortcuts"], {global: "Ctrl+Meta+N"});

const colorizer = add(top, "luisbocanegra.panel.colorizer");
conf(colorizer, ["General"], {
  globalSettings: __COLORIZER__,
  hideWidget: true,
  hiddenWidgets: JSON.stringify({widgets: notif ? [{name: "org.kde.plasma.notifications", id: notif.id, hide: true}] : []}),
  isEnabled: true,
});
if (colorizer) colorizer.reloadConfig();

// ---------- Dock ----------
const dock = new Panel;
dock.location = "bottom";
dock.height = 64;
dock.floating = true;
dock.hiding = "windowsgobelow";         // como no Mac: Dock sempre visível, flutuando, por cima das janelas (no modo "none" o Plasma o desgruda quando uma janela encosta)
dock.lengthMode = "fit";
dock.alignment = "center";
dock.opacity = "translucent";


const tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
  "applications:org.kde.dolphin.desktop",
  "applications:mac-apps.desktop",
  "applications:com.microsoft.Edge.desktop",
  "applications:org.mozilla.firefox.desktop",
  "applications:steam.desktop",
  "applications:systemsettings.desktop",
  "applications:org.kde.konsole.desktop",
  "applications:com.visualstudio.code.desktop",
]);
tasks.writeConfig("showOnlyCurrentDesktop", false);
tasks.writeConfig("groupingStrategy", 1);
tasks.writeConfig("iconSpacing", 0);

// Separador + Lixeira (widgets próprios, como no Mac)
add(dock, "org.mac.docksep");
add(dock, "org.mac.docktrash");


// vidro do Dock = fundo nativo do tema (panel-background.svgz), assim o desfoque segue os cantos arredondados

if (avisos.length) print("AVISO widgets trocados/ausentes: " + avisos.join(", ") + "\n");
print(panels().map(p => p.location + ":" + p.widgets().map(w => w.type).join(",")).join("\n"));
