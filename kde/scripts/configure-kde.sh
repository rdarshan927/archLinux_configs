#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

log "Applying KDE Plasma settings"
command -v kwriteconfig6 >/dev/null 2>&1 || die "kwriteconfig6 is required to configure Plasma."
command -v kreadconfig6 >/dev/null 2>&1 || die "kreadconfig6 is required to inspect Plasma settings."

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"

set_config() {
    local file="$1" group="$2" key="$3" value="$4" type="${5:-string}"
    local current
    current="$(kreadconfig6 --file "$file" --group "$group" --key "$key" 2>/dev/null || true)"
    if [[ "$current" == "$value" ]]; then
        skip "$file [$group] $key is already $value"
        return 0
    fi
    backup_file "$config_home/$file"
    if is_dry_run; then
        printf '[DRY RUN] Set %s [%s] %s=%s\n' "$file" "$group" "$key" "$value"
        return 0
    fi
    if [[ "$type" == "bool" ]]; then
        kwriteconfig6 --file "$file" --group "$group" --key "$key" --type bool "$value"
    else
        kwriteconfig6 --file "$file" --group "$group" --key "$key" "$value"
    fi
    ok "Set $file [$group] $key"
}

delete_config() {
    local file="$1" group="$2" key="$3"
    local current
    current="$(kreadconfig6 --file "$file" --group "$group" --key "$key" 2>/dev/null || true)"
    [[ -z "$current" ]] && { skip "$file [$group] $key is already unset"; return 0; }
    backup_file "$config_home/$file"
    if is_dry_run; then
        printf '[DRY RUN] Delete %s [%s] %s\n' "$file" "$group" "$key"
    else
        kwriteconfig6 --file "$file" --group "$group" --key "$key" --delete
        ok "Deleted $file [$group] $key"
    fi
}

set_config kdeglobals KDE LookAndFeelPackage org.kde.breezedark.desktop
set_config kdeglobals Icons Theme Papirus-Dark
set_config kdeglobals General font 'JetBrainsMono Nerd Font,10,-1,5,50,0,0,0,0,0'
set_config kdeglobals General fixed 'JetBrainsMono Nerd Font Mono,10,-1,5,50,0,0,0,0,0'
set_config kdeglobals KDE AnimationDurationFactor 0.8

set_config kwinrc Plugins blurEnabled true bool
set_config kwinrc Plugins translucencyEnabled true bool
set_config kwinrc Plugins contrastEnabled true bool
set_config kwinrc org.kde.kdecoration2 library org.kde.breeze
delete_config kwinrc org.kde.kdecoration2 theme
set_config kwinrc org.kde.kdecoration2 ButtonsOnLeft ''
set_config kwinrc org.kde.kdecoration2 ButtonsOnRight IAX
set_config kwinrc Desktops Number 4
set_config kwinrc Desktops Rows 1
set_config kwinrc Desktops Name_1 Main
set_config kwinrc Desktops Name_2 Code
set_config kwinrc Desktops Name_3 Browser
set_config kwinrc Desktops Name_4 Misc

if ! is_dry_run && command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || warn "Log out and back in to reload all KWin settings."
fi
