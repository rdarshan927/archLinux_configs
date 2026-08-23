# Reproducible KDE Plasma setup

This directory installs a minimal, Omarchy-inspired Arch Linux desktop using KDE-native functionality. The initial layer uses a Tokyo Night-inspired palette while keeping KDE Plasma, existing Fish behavior, and existing Kitty key bindings. It does not install Omarchy or Hyprland and never replaces generated Plasma panel state.

## Prerequisites and installation

Start from Arch Linux with KDE Plasma, a working network connection, and a user allowed to run `sudo pacman`. Then run:

```bash
git clone https://github.com/rdarshan927/archLinux_configs.git
cd archLinux_configs/kde
./install.sh
```

Inspect the planned file and package changes without modifying the system:

```bash
./install.sh --dry-run
```

To install only configurations, use `./install.sh --skip-packages`.

## Running individual scripts manually

Run these commands from the `kde` directory. Installing everything through
`./install.sh` is recommended because it runs the steps in the safe order, but
each part can also be run separately:

```bash
# Install official and optional AUR packages only
./scripts/install-packages.sh

# Back up existing Fish and Kitty files that differ from this repository
./scripts/backup-existing.sh

# Install the tracked Fish and Kitty configuration files
./scripts/install-configs.sh

# Apply tracked KDE appearance and virtual-desktop settings
./scripts/configure-kde.sh

# Apply conflict-aware KDE shortcuts
./scripts/configure-shortcuts.sh

# Generate application colors from the selected palette
./scripts/apply-theme.sh tokyo-night
```

Always run the backup script immediately before installing configurations:

```bash
./scripts/backup-existing.sh
./scripts/install-configs.sh
```

`scripts/common.sh` is a shared helper sourced by the other scripts and should
not be run directly.

## Layout

```text
kde/
├── install.sh                 # Main entry point
├── packages/
│   ├── official.txt           # Repository packages installed with pacman
│   └── aur.txt                # Optional packages installed with paru or yay
├── scripts/
│   ├── common.sh              # Shared output and dry-run helpers
│   ├── apply-theme.sh         # Generate colors from one theme palette
│   ├── backup-existing.sh     # Targeted, timestamped backups
│   ├── install-packages.sh    # Official and optional AUR packages
│   ├── install-configs.sh     # Idempotent configuration copies
│   ├── configure-kde.sh       # Targeted KDE appearance and desktop settings
│   └── configure-shortcuts.sh # Conflict-aware keyboard workflow
├── themes/
│   └── tokyo-night/
│       ├── palette.conf       # Single source of truth for colors
│       └── README.md
├── fish/                      # Existing Fish configuration
└── kitty/                     # Existing Kitty configuration and kittens
```

The installer copies tracked files into `$XDG_CONFIG_HOME` (or `~/.config`) only when their content differs. Copies are used because Fish state may legitimately change at runtime; keeping the repository clone is not required after installation.

## Backups and restoration

Only destination files that are about to change are backed up. Backups are stored below:

```text
${XDG_DATA_HOME:-$HOME/.local/share}/archLinux_configs/backups/<timestamp>-<process-id>/
```

The directory mirrors paths relative to `$HOME`, for example `.config/kitty/kitty.conf`. To revert, close the affected application and copy the desired backed-up file to the matching location under `$HOME`. Files that did not exist before installation have no backup; remove those individual installed files manually if needed. The installer never deletes configuration automatically.

## Packages

`packages/official.txt` contains one official repository package per line. This layer adds Papirus icons, btop, Fastfetch, and JetBrains Mono Nerd Font alongside the packages required by the existing Fish and Kitty configuration. Missing packages are installed with `sudo pacman -S --needed`; the installer never runs a full upgrade. `packages/aur.txt` is separate. If it contains packages, `paru` or `yay` is used without `sudo`; without either helper, the installer prints the manual package list.

## Tokyo Night layer

`themes/tokyo-night/palette.conf` is the only source of color values. `apply-theme.sh` generates:

- `~/.local/share/color-schemes/TokyoNight.colors` for KDE and Qt applications
- `~/.config/kitty/themes/current.conf`, included by the functional Kitty config
- `~/.config/fastfetch/config.jsonc`, with a deliberately small module list
- `~/.config/btop/themes/tokyo-night.theme`

The KDE configuration script changes only these targeted keys:

- Breeze Dark global appearance and the generated Tokyo Night color scheme
- Papirus Dark icons
- JetBrainsMono Nerd Font for general and fixed-width text
- animation duration factor `0.8`
- KWin blur, translucency, and background contrast effects enabled
- built-in Breeze window decorations with only minimize, maximize, and close buttons
- four one-row virtual desktops named Main, Code, Browser, and Misc

The Fish prompt continues to use the existing Starship initialization. The
theme script now generates `~/.config/starship.toml` with a compact two-line
prompt: shortened working directory and Git state on the left, command duration
on the right, and a simple status-colored prompt character. Username and host
are shown only for remote SSH sessions. Fish aliases and interactive behavior
are not changed.

The shortcut script checks the existing shortcut file for conflicts before assigning `Meta+Q`, `Meta+1` through `Meta+4`, and `Meta+Shift+1` through `Meta+Shift+4`. Plasma's existing `Meta` launcher shortcut is preserved. Application launch shortcuts remain manual for now because desktop service identifiers and default-browser handling vary between installations.

To preview theme generation without writing files:

```bash
./scripts/apply-theme.sh tokyo-night --dry-run
```

To add another theme, copy the Tokyo Night theme directory and change its palette values, `THEME_NAME`, and `KDE_COLOR_SCHEME`. Keep application colors generated from the palette rather than duplicating them by hand.

## Manual items and conservative choices

No wallpaper is stored yet, so none is downloaded or applied. No panel or widget state is automated because Plasma's generated widget IDs make wholesale panel replacement unsafe. Configure a top panel manually for now and add automation only after a reliable KDE-native method is verified.

For the current manual panel direction, place one panel at the top, keep it to a modest height, use an application launcher and virtual-desktop pager on the left, leave the center empty or use a clock, and keep only the system tray, network, audio, battery (on portable systems), and session controls on the right. This is intentionally guidance rather than generated applet configuration.

GTK appearance is also left unchanged in this pass. Forcing GTK settings would replace or merge separate GTK configuration files and may conflict with application-specific choices; Breeze Dark remains the recommended manual GTK theme when needed. No Kvantum package or configuration is installed because the KDE color scheme and Breeze styling provide the current layer without another theme engine.

## Reverting the layer

Close affected applications, locate the backup directory printed by the installer, and copy its files back to their matching paths under `$HOME`. This restores the previous `kdeglobals`, `kwinrc`, `kglobalshortcutsrc`, Kitty config, and any replaced generated application theme files. Remove a newly created file manually if it had no previous version and therefore no backup. Log out and back in after restoring KDE or shortcut configuration.

## Adding future KDE changes

First make and verify a customization on the current desktop. Identify the exact package or setting responsible, then add the package to the appropriate manifest and add a targeted, idempotent `kwriteconfig6` command to `scripts/configure-kde.sh`. Avoid committing whole generated files such as `kdeglobals`, `kwinrc`, or `plasma-org.kde.plasma.desktop-appletsrc` when a precise command can reproduce the change.

Panel layouts and other generated state remain manual until a safe, repeatable method has been verified. Restart Kitty and Fish after installation, then log out and back in if Plasma or shortcuts do not reload immediately.
