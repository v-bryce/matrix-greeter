# Matrix LightDM Greeter

A Matrix-style login screen for Ubuntu servers running LightDM, featuring falling Linux kernel source code in green-on-black with Cyrillic UI labels.

Designed for headless servers that sit at a login prompt — gives them something to look at while you SSH in.

## Features

- Falling Linux kernel source code (real C from `init/main.c` and `kernel/sched/core.c`)
- Cyrillic UI labels (ГРАНИЦА / Войти / пароль)
- Adjustable rain speed and colours
- Minimal terminal-only session (no full desktop required)
- Anti-sleep/anti-blank configuration included
- Clock display

## Screenshots

The login screen shows the matrix rain with a centered login box overlaid.

## Requirements

- Ubuntu 22.04+ (tested on Ubuntu 24.04)
- LightDM
- web-greeter 3.4.1+
- xterm (for terminal session)

## Quick Install

```bash
git clone https://github.com/YOUR_USERNAME/matrix-greeter.git
cd matrix-greeter
sudo ./install.sh
```

## Manual Install

### 1. Install packages

```bash
sudo apt update
sudo apt install -y lightdm xterm
```

### 2. Install web-greeter

Download the Ubuntu `.deb` from [web-greeter releases](https://github.com/JezerM/web-greeter/releases/tag/3.4.1):

```bash
wget https://github.com/JezerM/web-greeter/releases/download/3.4.1/web-greeter-3.4.1-ubuntu.deb
sudo apt install -y ./web-greeter-3.4.1-ubuntu.deb
```

### 3. Install the theme

```bash
sudo mkdir -p /usr/share/web-greeter/themes/matrix
sudo cp theme/index.html /usr/share/web-greeter/themes/matrix/index.html
```

### 4. Configure web-greeter

```bash
sudo cp config/web-greeter.yml /etc/lightdm/web-greeter.yml
```

Or edit `/etc/lightdm/web-greeter.yml` manually and set:

```yaml
greeter:
    debug_mode: false
    theme: matrix
    screensaver_timeout: 0
```

### 5. Configure LightDM

```bash
sudo cp config/50-matrix.conf /etc/lightdm/lightdm.conf.d/50-matrix.conf
sudo cp scripts/lightdm-setup.sh /usr/local/bin/lightdm-setup.sh
sudo chmod +x /usr/local/bin/lightdm-setup.sh
```

### 6. Install terminal session (optional)

If you want a minimal terminal session instead of a full GNOME desktop:

```bash
sudo cp config/terminal.desktop /usr/share/xsessions/terminal.desktop
sudo cp scripts/terminal-session.sh /usr/local/bin/terminal-session.sh
sudo chmod +x /usr/local/bin/terminal-session.sh
```

### 7. Prevent suspend and screen blanking

```bash
# Mask suspend targets
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

# Prevent logind from suspending
sudo mkdir -p /etc/systemd/logind.conf.d
sudo cp config/nosuspend.conf /etc/systemd/logind.conf.d/nosuspend.conf
sudo systemctl restart systemd-logind

# Prevent kernel console blanking
echo 'kernel.consoleblank=0' | sudo tee /etc/sysctl.d/99-noblank.conf
sudo sysctl -p /etc/sysctl.d/99-noblank.conf

# Disable GNOME power management (if GNOME is installed)
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
gsettings set org.gnome.settings-daemon.plugins.power idle-dim false
gsettings set org.gnome.settings-daemon.plugins.power lid-close-ac-action 'nothing'
gsettings set org.gnome.settings-daemon.plugins.power lid-close-battery-action 'nothing'
```

### 8. Switch to LightDM

```bash
sudo dpkg-reconfigure lightdm
```

Select `lightdm` when prompted, then reboot.

### 9. Daily reboot (optional)

```bash
sudo crontab -e
# Add: 0 3 * * * /sbin/reboot
```

## Recovery

If you get locked out, SSH in and:

```bash
sudo dpkg-reconfigure gdm3
sudo reboot
```

Or from a TTY (`Ctrl+Alt+F3`):

```bash
sudo systemctl stop lightdm
sudo systemctl start gdm3
```

## Customisation

### Change colours

Edit `theme/index.html` — the main colour values are:

- `#00cc33` — primary green (UI elements, text)
- `#77dd88` — bright head of rain drops
- `rgba(0, 204, 51, ...)` — green with varying opacity

### Change rain speed

Adjust `frameInterval` in the script section (higher = slower):

```js
var frameInterval = 55; // milliseconds between frames
```

### Change hostname label

Edit the HTML directly:

```html
<div class="hostname" id="hostname">ГРАНИЦА</div>
```

### Change language

The UI labels are in the HTML — search for Войти, пароль, сессия, etc.

## Known Issues

- Google Fonts cannot be loaded (greeter has no network access) — uses system monospace fonts
- `lightdm` object is injected asynchronously — the theme polls for it at startup
- web-greeter uses `user.username` not `user.name`
- Signal callbacks require `.connect()` registration

## Credits

- [web-greeter](https://github.com/JezerM/web-greeter) by JezerM
- [LightDM](https://github.com/canonical/lightdm) by Canonical
- Linux kernel source fragments from `init/main.c` and `kernel/sched/core.c`

## License

MIT
