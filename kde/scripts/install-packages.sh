#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
KDE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

read_package_list() {
    local file="$1"
    sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$file"
}

mapfile -t official_packages < <(read_package_list "$KDE_DIR/packages/official.txt")
mapfile -t aur_packages < <(read_package_list "$KDE_DIR/packages/aur.txt")

log "Checking official Arch packages"
missing_official=()
for package in "${official_packages[@]}"; do
    if pacman -Q "$package" >/dev/null 2>&1; then
        skip "$package already installed"
    else
        missing_official+=("$package")
    fi
done

if ((${#missing_official[@]})); then
    if is_dry_run; then
        printf '[DRY RUN] sudo pacman -S --needed'
        printf ' %q' "${missing_official[@]}"
        printf '\n'
    else
        sudo pacman -S --needed "${missing_official[@]}"
    fi
else
    ok "All official packages are installed"
fi

if ((${#aur_packages[@]} == 0)); then
    skip "No AUR packages are currently configured"
    exit 0
fi

aur_helper=""
for candidate in paru yay; do
    if command -v "$candidate" >/dev/null 2>&1; then
        aur_helper="$candidate"
        break
    fi
done

if [[ -z "$aur_helper" ]]; then
    warn "No supported AUR helper found. Install these packages manually:"
    printf '  %s\n' "${aur_packages[@]}"
elif is_dry_run; then
    printf '[DRY RUN] %q -S --needed' "$aur_helper"
    printf ' %q' "${aur_packages[@]}"
    printf '\n'
else
    log "Installing AUR packages with $aur_helper (without sudo)"
    "$aur_helper" -S --needed "${aur_packages[@]}"
fi

