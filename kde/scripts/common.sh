#!/usr/bin/env bash

# Shared helpers for the KDE installer scripts.

declare -Ag BACKUP_SEEN=()

log() {
    printf '==> %s\n' "$*"
}

ok() {
    printf '[OK] %s\n' "$*"
}

skip() {
    printf '[SKIP] %s\n' "$*"
}

warn() {
    printf '[WARN] %s\n' "$*" >&2
}

die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}

is_dry_run() {
    [[ "${DRY_RUN:-0}" == "1" ]]
}

ensure_backup_dir() {
    : "${BACKUP_DIR:=${XDG_DATA_HOME:-$HOME/.local/share}/archLinux_configs/backups/$(date '+%Y%m%d-%H%M%S')-$$}"
    export BACKUP_DIR
}

backup_file() {
    local target="$1"
    local relative backup_path

    [[ -e "$target" || -L "$target" ]] || return 0
    [[ -n "${BACKUP_SEEN[$target]:-}" ]] && return 0
    BACKUP_SEEN["$target"]=1
    ensure_backup_dir
    if [[ "$target" == "$HOME/"* ]]; then
        relative="${target#"$HOME"/}"
    else
        relative="external/${target#/}"
    fi
    backup_path="$BACKUP_DIR/$relative"
    [[ -e "$backup_path" || -L "$backup_path" ]] && return 0

    if is_dry_run; then
        printf '[DRY RUN] Back up %s to %s\n' "$target" "$backup_path"
        return 0
    fi
    mkdir -p -- "$(dirname -- "$backup_path")"
    cp -a -- "$target" "$backup_path"
    ok "Backed up $target"
}
