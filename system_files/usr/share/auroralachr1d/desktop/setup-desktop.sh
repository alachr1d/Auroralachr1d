#!/bin/bash
# Applies Chris's KDE desktop setup to the current user. Safe to run again.
set -euo pipefail
SRC=/usr/share/auroralachr1d/desktop
kw() { kwriteconfig6 "$@"; }
kr() { kreadconfig6 "$@"; }

echo "== 3x3 virtual desktops"
kw --file kwinrc --group Desktops --key Number 9
kw --file kwinrc --group Desktops --key Rows 3
for i in $(seq 1 9); do
  [ -n "$(kr --file kwinrc --group Desktops --key Id_$i)" ] || kw --file kwinrc --group Desktops --key Id_$i "$(cat /proc/sys/kernel/random/uuid)"
done

echo "== Ctrl+Super+1..9 (number pad and top row) switch desktops"
for i in $(seq 1 9); do
  kw --file kglobalshortcutsrc --group kwin --key "Switch to Desktop $i" "Ctrl+Meta+Num+$i"$'\t'"Ctrl+Meta+$i,none,Switch to Desktop $i"
done

echo "== Num Lock on at login"
kw --file kcminputrc --group Keyboard --key NumLock 0

echo "== Window rules: app -> desktop"
d() { kr --file kwinrc --group Desktops --key Id_$1; }
rule() { # group description class-regex desktop
  kw --file kwinrulesrc --group "$1" --key Description "$2"
  kw --file kwinrulesrc --group "$1" --key wmclass "$3"
  kw --file kwinrulesrc --group "$1" --key wmclassmatch 3
  kw --file kwinrulesrc --group "$1" --key wmclasscomplete false
  kw --file kwinrulesrc --group "$1" --key desktops "$(d "$4")"
  kw --file kwinrulesrc --group "$1" --key desktopsrule 3
}
rule desk1 "Chrome on 1" '^(google-chrome|com\.google\.Chrome)$' 1
rule desk2 "Konsole on 2" 'konsole' 2
rule desk3 "Claude on 3" 'fmpnliohjhemenmnlpbfagaolkdacoja' 3
rule desk4 "Firefox on 4" 'firefox' 4
rule desk4b "Thunderbird on 4" '[Tt]hunderbird' 4
rule desk5 "WinBox on 5" '^WinBox$' 5
rule desk5b "Wireshark on 5" '[Ww]ireshark' 5
rule desk7a "System Settings on 7" 'systemsettings' 7
rule desk7b "Bazaar on 7" '[Bb]azaar' 7
rule desk7c "Filelight on 7" 'filelight' 7
rule desk8 "Dolphin on 8" 'dolphin' 8
rule desk9 "Virtual Machines on 9" 'virt-manager' 9
rule desk9b "Remmina on 9" '[Rr]emmina' 9
# Konsole opens maximized; Chrome can't steal focus (keeps the browser tool from switching desktops)
for k in maximizehoriz maximizevert; do
  kw --file kwinrulesrc --group desk2 --key $k true
  kw --file kwinrulesrc --group desk2 --key ${k}rule 3
done
kw --file kwinrulesrc --group desk1 --key fsplevel 4
kw --file kwinrulesrc --group desk1 --key fsplevelrule 2
kw --file kwinrulesrc --group General --key rules desk1,desk2,desk3,desk4,desk4b,desk5,desk5b,desk7a,desk7b,desk7c,desk8,desk9,desk9b
kw --file kwinrulesrc --group General --key count 13

echo "== Left/right screen placement script"
mkdir -p ~/.local/share/kwin/scripts
rm -rf ~/.local/share/kwin/scripts/deskpairs
cp -r "$SRC/kwin-deskpairs" ~/.local/share/kwin/scripts/deskpairs
kw --file kwinrc --group Plugins --key deskpairsEnabled true

echo "== Konsole 2x2 layout"
mkdir -p ~/.local/share/konsole ~/.local/share/applications
cp "$SRC/quad.json" ~/.local/share/konsole/quad.json
cat > ~/.local/share/applications/konsole-quad.desktop <<EOD
[Desktop Entry]
Type=Application
Name=Konsole 2x2
Icon=utilities-terminal
Exec=konsole --layout $HOME/.local/share/konsole/quad.json
EOD
kw --file konsolerc --group "Notification Messages" --key CloseAllTabs true
kw --file konsolerc --group "Notification Messages" --key CloseAllEmptyTabs true

echo "== Login layout (edit ~/.local/bin/desktop-layout per machine)"
mkdir -p ~/.local/bin ~/.config/autostart
# Earlier hand-made version on the XPS was called xps-layout: keep it, under the new name
if [ -e ~/.local/bin/xps-layout ] && [ ! -e ~/.local/bin/desktop-layout ]; then mv ~/.local/bin/xps-layout ~/.local/bin/desktop-layout; fi
rm -f ~/.config/autostart/xps-layout.desktop ~/.config/autostart/konsole-quad.desktop ~/.config/autostart/konsole-quad2.desktop
[ -e ~/.local/bin/desktop-layout ] || install -m 0755 "$SRC/desktop-layout" ~/.local/bin/desktop-layout
cat > ~/.config/autostart/desktop-layout.desktop <<EOD
[Desktop Entry]
Type=Application
Name=Desktop layout
Exec=$HOME/.local/bin/desktop-layout
X-KDE-autostart-phase=2
EOD
kw --file ksmserverrc --group General --key loginMode emptySession

if [ -d ~/projects/aurora-setup ] && command -v claude >/dev/null; then
  echo "== Claude Remote Control at login (on desktop 6)"
  cat > ~/.config/autostart/claude-code.desktop <<EOD
[Desktop Entry]
Type=Application
Name=Claude Remote Control
Exec=konsole -p "LocalTabTitleFormat=Remote Control" --workdir $HOME/projects/aurora-setup -e bash -lc "claude remote-control; exec bash"
X-KDE-autostart-phase=2
EOD
fi

echo "== All taskbars auto-hide"
if busctl --user status org.kde.plasmashell >/dev/null 2>&1; then
  dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
    string:'panels().forEach(function (p) { p.hiding = "autohide"; })' >/dev/null || echo "   (taskbar step skipped)"
fi

dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
echo
echo "Done. Log out and back in to finish."
echo "Still by hand: System Settings > Login Screen > Apply Plasma Settings (Num Lock + background there),"
echo "a taskbar on each extra screen (right-click its desktop > Add Panel), and a Notes widget for your tips."
