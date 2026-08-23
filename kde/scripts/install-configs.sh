#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
KDE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

install_config() {
    local source_file="$1"
    local destination="$2"
    local staged_file

    if [[ -f "$destination" && ! -L "$destination" ]] && cmp -s "$source_file" "$destination"; then
        skip "$destination is already current"
        return 0
    fi
    if is_dry_run; then
        printf '[DRY RUN] Install %s to %s\n' "$source_file" "$destination"
        return 0
    fi

    mkdir -p -- "$(dirname -- "$destination")"
    staged_file="${destination}.archLinux_configs.$$"
    trap 'rm -f -- "$staged_file"' RETURN
    install -m 0644 -- "$source_file" "$staged_file"
    mv -f -- "$staged_file" "$destination"
    trap - RETURN
    ok "Installed $destination"
}

log "Installing Fish configuration"
install_config "$KDE_DIR/fish/config.fish" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"
install_config "$KDE_DIR/fish/fish_variables" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/fish_variables"
install_config "$KDE_DIR/fish/auto-Hypr.fish" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/auto-Hypr.fish"

log "Installing Kitty configuration"
install_config "$KDE_DIR/kitty/kitty.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/kitty.conf"
install_config "$KDE_DIR/kitty/search.py" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/search.py"
install_config "$KDE_DIR/kitty/scroll_mark.py" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/scroll_mark.py"
