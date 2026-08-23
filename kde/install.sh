#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=scripts/common.sh
source "$SCRIPT_DIR/scripts/common.sh"

usage() {
    cat <<'EOF'
Usage: ./install.sh [--dry-run] [--skip-packages]

  --dry-run        Show changes without installing packages or writing files.
  --skip-packages  Install configurations without changing packages.
  -h, --help       Show this help.
EOF
}

DRY_RUN=0
SKIP_PACKAGES=0
while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --skip-packages) SKIP_PACKAGES=1 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "Unknown option: $1" ;;
    esac
    shift
done
export DRY_RUN

[[ -r /etc/arch-release ]] || die "This installer supports Arch Linux only."

required=(awk bash cmp cp date dirname install mkdir mktemp mv pacman rm sed)
if [[ "$SKIP_PACKAGES" == "0" && "$DRY_RUN" == "0" ]]; then
    required+=(sudo)
fi
for command_name in "${required[@]}"; do
    command -v "$command_name" >/dev/null 2>&1 || die "Required command not found: $command_name"
done

if [[ "${XDG_CURRENT_DESKTOP:-}" != *KDE* && "${XDG_CURRENT_DESKTOP:-}" != *Plasma* ]]; then
    warn "A KDE Plasma session was not detected; files can still be installed."
fi

log "Arch Linux KDE configuration installer"
is_dry_run && warn "Dry run: no packages or files will be changed."

if [[ "$SKIP_PACKAGES" == "1" ]]; then
    skip "Package installation disabled by --skip-packages"
else
    "$SCRIPT_DIR/scripts/install-packages.sh"
fi

# One location is shared by backup and config installation for this run.
BACKUP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/archLinux_configs/backups/$(date '+%Y%m%d-%H%M%S')-$$"
export BACKUP_DIR
"$SCRIPT_DIR/scripts/backup-existing.sh"
"$SCRIPT_DIR/scripts/install-configs.sh"
"$SCRIPT_DIR/scripts/apply-theme.sh" tokyo-night
"$SCRIPT_DIR/scripts/configure-kde.sh"
"$SCRIPT_DIR/scripts/configure-shortcuts.sh"

printf '\n'
ok "KDE configuration setup finished"
if [[ -d "$BACKUP_DIR" ]]; then
    printf 'Backups: %s\n' "$BACKUP_DIR"
else
    printf 'Backups: none needed\n'
fi
printf 'Restart Kitty and Fish to load their installed configurations.\n'
printf 'Log out and back in if Plasma appearance or global shortcuts do not reload immediately.\n'
