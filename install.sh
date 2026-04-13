#!/bin/bash
set -e

# Matrix LightDM Greeter - Install Script
# Run as root or with sudo

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root: sudo ./install.sh"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== Matrix Greeter Installer ==="
echo ""

# 1. Install packages
echo "[1/9] Installing packages..."
apt update -qq
apt install -y lightdm xterm x11-xserver-utils

# 2. Install web-greeter
echo "[2/9] Installing web-greeter..."
if ! command -v web-greeter &> /dev/null; then
  TMPDIR=$(mktemp -d)
  chmod 755 "$TMPDIR"
  wget -q -O "$TMPDIR/web-greeter.deb" https://github.com/JezerM/web-greeter/releases/download/3.4.1/web-greeter-3.4.1-ubuntu.deb
  chmod 644 "$TMPDIR/web-greeter.deb"
  apt install -y "$TMPDIR/web-greeter.deb"
  rm -rf "$TMPDIR"
else
  echo "  web-greeter already installed, skipping."
fi

# 3. Install theme
echo "[3/9] Installing Matrix theme..."
mkdir -p /usr/share/web-greeter/themes/matrix
cp "$SCRIPT_DIR/theme/index.html" /usr/share/web-greeter/themes/matrix/index.html

# 4. Configure web-greeter
echo "[4/9] Configuring web-greeter..."
cp "$SCRIPT_DIR/config/web-greeter.yml" /etc/lightdm/web-greeter.yml

# 5. Install scripts
echo "[5/9] Installing scripts..."
cp "$SCRIPT_DIR/scripts/lightdm-setup.sh" /usr/local/bin/lightdm-setup.sh
chmod +x /usr/local/bin/lightdm-setup.sh
cp "$SCRIPT_DIR/scripts/terminal-session.sh" /usr/local/bin/terminal-session.sh
chmod +x /usr/local/bin/terminal-session.sh

# 6. Configure LightDM
echo "[6/9] Configuring LightDM..."
mkdir -p /etc/lightdm/lightdm.conf.d
cp "$SCRIPT_DIR/config/50-matrix.conf" /etc/lightdm/lightdm.conf.d/50-matrix.conf

# 7. Install terminal session
echo "[7/9] Installing terminal session..."
mkdir -p /usr/share/xsessions
cp "$SCRIPT_DIR/config/terminal.desktop" /usr/share/xsessions/terminal.desktop

# 8. Prevent suspend and screen blanking
echo "[8/9] Disabling suspend and screen blanking..."
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target 2>/dev/null || true

mkdir -p /etc/systemd/logind.conf.d
cp "$SCRIPT_DIR/config/nosuspend.conf" /etc/systemd/logind.conf.d/nosuspend.conf
systemctl restart systemd-logind

echo 'kernel.consoleblank=0' > /etc/sysctl.d/99-noblank.conf
sysctl -p /etc/sysctl.d/99-noblank.conf 2>/dev/null || true

# Try to disable GNOME power management (may fail if not running GNOME)
sudo -u "${SUDO_USER:-$USER}" gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing' 2>/dev/null || true
sudo -u "${SUDO_USER:-$USER}" gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing' 2>/dev/null || true
sudo -u "${SUDO_USER:-$USER}" gsettings set org.gnome.settings-daemon.plugins.power idle-dim false 2>/dev/null || true
sudo -u "${SUDO_USER:-$USER}" gsettings set org.gnome.settings-daemon.plugins.power lid-close-ac-action 'nothing' 2>/dev/null || true
sudo -u "${SUDO_USER:-$USER}" gsettings set org.gnome.settings-daemon.plugins.power lid-close-battery-action 'nothing' 2>/dev/null || true

# 9. Set up daily reboot cron
echo "[9/9] Setting up daily 3am reboot..."
(crontab -l 2>/dev/null | grep -v '/sbin/reboot'; echo "0 3 * * * /sbin/reboot") | crontab -

echo ""
echo "=== Installation complete ==="
echo ""
echo "To activate, run:"
echo "  sudo dpkg-reconfigure lightdm"
echo "  sudo reboot"
echo ""
echo "To revert to GDM:"
echo "  sudo dpkg-reconfigure gdm3"
echo "  sudo reboot"
echo ""
echo "Customise the hostname label in:"
echo "  /usr/share/web-greeter/themes/matrix/index.html"
echo "  (search for ГРАНИЦА and replace with your hostname)"
