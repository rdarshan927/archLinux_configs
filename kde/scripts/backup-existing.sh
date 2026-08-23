#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
KDE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

ensure_backup_dir

backup_if_changed() {
    local source_file="$1"
    local destination="$2"
    local relative_destination backup_path

    [[ -e "$destination" || -L "$destination" ]] || return 0
    if [[ -f "$destination" && ! -L "$destination" ]] && cmp -s "$source_file" "$destination"; then
        return 0
    fi

    relative_destination="${destination#"$HOME"/}"
    backup_path="$BACKUP_DIR/$relative_destination"
    if is_dry_run; then
        printf '[DRY RUN] Back up %s to %s\n' "$destination" "$backup_path"
        return 0
    fi

    mkdir -p -- "$(dirname -- "$backup_path")"
    cp -a -- "$destination" "$backup_path"
    ok "Backed up $destination"
}

log "Checking configurations that need backups"
backup_if_changed "$KDE_DIR/fish/config.fish" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"
backup_if_changed "$KDE_DIR/fish/fish_variables" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/fish_variables"
backup_if_changed "$KDE_DIR/fish/auto-Hypr.fish" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/auto-Hypr.fish"
backup_if_changed "$KDE_DIR/kitty/kitty.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/kitty.conf"
backup_if_changed "$KDE_DIR/kitty/search.py" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/search.py"
backup_if_changed "$KDE_DIR/kitty/scroll_mark.py" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/scroll_mark.py"

if [[ -d "$BACKUP_DIR" ]]; then
    ok "Changed configurations backed up to $BACKUP_DIR"
else
    skip "No existing configurations need backup"
fi
