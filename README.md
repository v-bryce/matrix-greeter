# Matrix LightDM Greeter

A Matrix-style login screen for Ubuntu servers running LightDM. The falling rain can display Linux kernel C source code **or** Russian literary prose from *Война и мир* (War and Peace) by Tolstoy — switchable at any time from the login screen itself.

Designed for headless servers that sit at a login prompt — gives them something to look at while you SSH in.

## Features

- **Three rain sources**, selectable live from the login screen:
  - **К** — Linux kernel C source (`init/main.c`, `kernel/sched/core.c`) in classic Matrix green
  - **В** — *Война и мир* in Russian Cyrillic (~1 000 lines of prose) in amber/gold
  - **Б** — Both: alternates automatically every 20–45 seconds, colour changes on each switch
- Cyrillic UI labels (ГРАНИЦА / Войти / пароль)
- Adjustable rain speed and colour palettes
- Minimal terminal-only session (no full desktop required)
- Anti-sleep/anti-blank configuration included
- Clock display

## Screenshots

The login screen shows the matrix rain with a centred login box overlaid.  
The source mode buttons (`К В Б`) appear at bottom-left next to the version label.

## Requirements

- Ubuntu 22.04+ (tested on Ubuntu 24.04)
- LightDM
- web-greeter 3.4.1+
- xterm (for terminal session)
- x11-xserver-utils (provides `xset` for screen blank prevention)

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
sudo apt install -y lightdm xterm x11-xserver-utils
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

The install script handles this automatically. If you need to fix an existing install or troubleshoot, see the **Troubleshooting** section below.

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

### Source mode selector

Three small buttons appear at bottom-left of the login screen:

| Button | Label | Source | Rain colour |
|--------|-------|--------|-------------|
| К | Kernel | Linux kernel C (`init/main.c`, `kernel/sched/core.c`) | Green |
| В | Война и мир | Tolstoy's *War and Peace* in Russian | Amber/gold |
| Б | Оба (Both) | Alternates automatically every 20–45 s | Switches with source |

Clicking any button takes effect immediately and resets the drops.

### Colour palettes

Each source uses its own colour pair, defined near the top of the script section in `theme/index.html`:

```js
const palette = {
  kernel: { head: '#77dd88', trail: 'rgba(0, 204, 51, 0.6)' },
  war:    { head: '#ffbb44', trail: 'rgba(204, 136, 0, 0.6)' },
};
```

- `head` — the bright leading character of each falling column
- `trail` — the dimmer character one step behind it

To change the kernel rain to a cyan palette, for example:

```js
kernel: { head: '#44ddff', trail: 'rgba(0, 170, 204, 0.6)' },
```

### Both-mode switch interval

In `theme/index.html`, find `scheduleBothSwitch`:

```js
var delay = (20 + Math.random() * 30) * 1000;
```

This gives a random interval between 20 and 50 seconds. Adjust the numbers to taste.

### Adding or replacing source text

`kernelSrc` and `warAndPeaceSrc` are JavaScript string arrays joined with `\n`.  
The rain reads the combined string character by character, wrapping at the end.

To add your own source, define a new array and register it in `setMode`:

```js
const mySource = [
  'line one of your text',
  'line two of your text',
  // ...
].join('\n');
```

Then add a new palette entry and a button in the HTML to call `setMode('mine')`.

### Change rain speed

Adjust `frameInterval` in the script section (higher = slower):

```js
const frameInterval = 55; // milliseconds between frames
```

### Change hostname label

Edit the HTML directly:

```html
<div class="hostname" id="hostname">ГРАНИЦА</div>
```

### Change UI language

The UI labels are in the HTML — search for `Войти`, `пароль`, `сессия`, etc.

## How the rain works

The canvas animation (`drawMatrix`) runs at the configured frame interval.  
Each column tracks two state values:

- `drops[i]` — the current vertical position (in character rows)
- `offsets[i]` — the current character index into the active source string

On every frame:

1. A semi-transparent black rectangle is drawn over the canvas (`rgba(0,0,0,0.04)`), fading older characters.
2. For each column, the character at `activeSource[offsets[i]]` is drawn at the column's current position in the head colour.
3. The previous character is drawn one row above in the trail colour.
4. `offsets[i]` advances by one (wraps at source length).
5. When a column falls off the bottom of the screen, it resets to the top at a random position in the source string.

Switching source (including the automatic switch in **Б** mode) calls `initDrops()`, which randomises all drop positions into the new source string, giving an immediate clean transition.

## Troubleshooting

### Screen blanking

The screen going blank after ~5 minutes is the most common issue. There are **three independent blanking mechanisms** that all need to be disabled:

**1. X server screensaver (the main culprit)**

The X screensaver defaults to a 300-second timeout and something (likely GNOME settings daemon) keeps resetting it, so a one-time `xset s off` at startup is NOT enough. The install script sets up a background loop in `lightdm-setup.sh` that resets it every 60 seconds.

To verify (via SSH):

```bash
sudo -u lightdm DISPLAY=:0 xset q | grep -A3 "Screen Saver"
```

You want `timeout: 0` and `cycle: 0`. If you see `timeout: 300`, wait 60 seconds for the loop to correct it and check again.

Requires `x11-xserver-utils` package (provides `xset`):

```bash
sudo apt install x11-xserver-utils
```

**2. web-greeter's own screensaver**

`screensaver_timeout` in `/etc/lightdm/web-greeter.yml` defaults to 300 seconds. The install script sets this to 0, but if you're troubleshooting an existing install:

```bash
sudo sed -i 's/screensaver_timeout: 300/screensaver_timeout: 0/' /etc/lightdm/web-greeter.yml
```

**3. DPMS (monitor power management)**

DPMS can blank the display independently. Handled by the `xset -dpms` in `lightdm-setup.sh`.

### Screen blanking quick fix

If you're on an existing install where the screen keeps blanking, run all of these:

```bash
# Ensure xset is available
sudo apt install -y x11-xserver-utils

# Set web-greeter timeout to 0
sudo sed -i 's/screensaver_timeout: 300/screensaver_timeout: 0/' /etc/lightdm/web-greeter.yml

# Install the persistent display setup script
sudo tee /usr/local/bin/lightdm-setup.sh << 'SETUP'
#!/bin/bash
setxkbmap us
xset s 0 0
xset s off
xset s noblank
xset s noexpose
xset -dpms
while true; do
  sleep 60
  xset s 0 0
  xset s off
  xset s noblank
  xset -dpms
done &
SETUP
sudo chmod +x /usr/local/bin/lightdm-setup.sh

# Ensure LightDM uses the script
grep -q "display-setup-script" /etc/lightdm/lightdm.conf.d/50-matrix.conf || \
  sudo sed -i '/\[Seat:\*\]/a display-setup-script=/usr/local/bin/lightdm-setup.sh' \
  /etc/lightdm/lightdm.conf.d/50-matrix.conf

# Disable kernel console blanking (may fail on some kernels — that's OK)
echo 'kernel.consoleblank=0' | sudo tee /etc/sysctl.d/99-noblank.conf
sudo sysctl -p /etc/sysctl.d/99-noblank.conf 2>/dev/null || true

# Restart
sudo systemctl restart lightdm
```

### Machine going to sleep (separate from screen blanking)

If the machine itself suspends (loses network, SSH drops):

```bash
# Mask suspend targets
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

# Override logind
sudo mkdir -p /etc/systemd/logind.conf.d
sudo tee /etc/systemd/logind.conf.d/nosuspend.conf << 'EOF'
[Login]
HandleSuspendKey=ignore
HandleHibernateKey=ignore
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
IdleAction=ignore
EOF
sudo systemctl restart systemd-logind

# Disable GNOME power management (if installed)
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing' 2>/dev/null
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing' 2>/dev/null
gsettings set org.gnome.settings-daemon.plugins.power idle-dim false 2>/dev/null
gsettings set org.gnome.settings-daemon.plugins.power lid-close-ac-action 'nothing' 2>/dev/null
gsettings set org.gnome.settings-daemon.plugins.power lid-close-battery-action 'nothing' 2>/dev/null
```

### Login button not working

Ensure the theme version is v6.0+. Key issues fixed across versions:

- `lightdm` object is injected asynchronously — the theme must poll for it (not check once at load)
- web-greeter uses `user.username` not `user.name`
- Signal callbacks require `.connect()` registration
- No Google Fonts import (greeter has no network) — must use local fonts only
- No arrow functions or template literals in older web-greeter builds — theme uses `var` and string concatenation

## Known Issues

- Google Fonts cannot be loaded (greeter has no network access) — uses system monospace fonts
- `lightdm` object is injected asynchronously — the theme polls for it at startup
- web-greeter uses `user.username` not `user.name`
- Signal callbacks require `.connect()` registration
- X screensaver timeout gets reset by other processes — requires a persistent loop to maintain
- `kernel.consoleblank` sysctl may not exist on all kernels — this is harmless

## Credits

- [web-greeter](https://github.com/JezerM/web-greeter) by JezerM
- [LightDM](https://github.com/canonical/lightdm) by Canonical
- Linux kernel source fragments from `init/main.c` and `kernel/sched/core.c`
- *Война и мир* (War and Peace) by Лев Николаевич Толстой (Leo Tolstoy, 1869) — public domain

## License

MIT
