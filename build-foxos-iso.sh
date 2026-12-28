#!/bin/bash
# FoxOS: Debian 13 + KDE Plasma + Firefox + installer. Run with sudo on Debian 13, 25 GB free.
set -e
apt-get update && apt-get install -y live-build
mkdir -p foxos-build && cd foxos-build
lb config --distribution trixie --archive-areas "main contrib non-free-firmware" \
  --binary-images iso-hybrid --iso-volume FoxOS
I=config/includes.chroot
mkdir -p config/package-lists config/hooks/normal $I/etc/xdg/autostart $I/etc/sddm.conf.d $I/usr/local/bin
cat > config/package-lists/foxos.list.chroot <<'EOF'
kde-standard sddm plasma-nm plasma-pa powerdevil bluedevil print-manager plasma-discover
kde-config-screenlocker plasma-workspace-wallpapers kcalc gwenview okular vlc libreoffice
firefox-esr qdbus-qt6 calamares calamares-settings-debian cups sudo
firmware-linux firmware-iwlwifi firmware-realtek firmware-atheros
EOF

cat > $I/usr/local/bin/foxos-setup <<'EOF'
#!/bin/sh
# First login only: lay out the top bar and floating dock.
[ -e "$HOME/.config/foxos-done" ] && exit 0
sleep 5
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
panels().forEach(function(p){p.remove()});
var top = new Panel; top.location = "top"; top.height = 30; top.floating = false;
top.addWidget("org.kde.plasma.kickoff");
top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");
top.addWidget("org.kde.plasma.digitalclock");
var dock = new Panel; dock.location = "bottom"; dock.height = 58;
dock.floating = true; dock.lengthMode = "fit"; dock.alignment = "center";
dock.hiding = "dodgewindows"; dock.opacity = "translucent";
var t = dock.addWidget("org.kde.plasma.icontasks");
t.currentConfigGroup = ["General"];
t.writeConfig("launchers", ["applications:firefox-esr.desktop","applications:org.kde.dolphin.desktop",
 "applications:org.kde.konsole.desktop","applications:org.kde.kate.desktop",
 "applications:systemsettings.desktop","applications:org.kde.discover.desktop"]);
' && mkdir -p "$HOME/.config" && touch "$HOME/.config/foxos-done"
firefox-esr &
EOF
chmod +x $I/usr/local/bin/foxos-setup

cat > $I/etc/xdg/autostart/foxos-setup.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=FoxOS setup
Exec=/usr/local/bin/foxos-setup
OnlyShowIn=KDE;
EOF

cat > config/hooks/normal/9000-foxos.hook.chroot <<'EOF'
#!/bin/sh
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="FoxOS 1.0"/; s/^NAME=.*/NAME="FoxOS"/' /usr/lib/os-release
EOF
chmod +x config/hooks/normal/9000-foxos.hook.chroot
lb build
cp live-image-amd64.hybrid.iso ../foxos.iso
echo "Done: foxos.iso"
