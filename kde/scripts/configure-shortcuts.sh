#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

command -v kwriteconfig6 >/dev/null 2>&1 || die "kwriteconfig6 is required to configure shortcuts."
command -v kreadconfig6 >/dev/null 2>&1 || die "kreadconfig6 is required to inspect shortcuts."
shortcut_file="${XDG_CONFIG_HOME:-$HOME/.config}/kglobalshortcutsrc"

shortcut_conflicts() {
    local desired="$1" group="$2" key="$3"
    [[ -f "$shortcut_file" ]] || return 1
    awk -v wanted="$desired" -v wanted_group="$group" -v wanted_key="$key" '
        /^\[/ { current_group=$0; gsub(/^\[|\]$/, "", current_group) }
        index($0, wanted) && !(current_group == wanted_group && index($0, wanted_key "=") == 1) { found=1 }
        END { exit !found }
    ' "$shortcut_file"
}

set_shortcut() {
    local group="$1" key="$2" desired="$3" default="$4" label="$5"
    local value="$desired,$default,$label" current
    current="$(kreadconfig6 --file kglobalshortcutsrc --group "$group" --key "$key" 2>/dev/null || true)"
    [[ "$current" == "$value" ]] && { skip "$desired already assigned to $label"; return 0; }
    if shortcut_conflicts "$desired" "$group" "$key"; then
        warn "Shortcut $desired is already used; keeping the existing assignment and skipping $label."
        return 0
    fi
    backup_file "$shortcut_file"
    if is_dry_run; then
        printf '[DRY RUN] Assign %s to %s\n' "$desired" "$label"
    else
        kwriteconfig6 --file kglobalshortcutsrc --group "$group" --key "$key" "$value"
        ok "Assigned $desired to $label"
    fi
}

log "Configuring conflict-aware KDE shortcuts"
set_shortcut kwin 'Window Close' 'Meta+Q' 'Alt+F4' 'Close Window'
for desktop in 1 2 3 4; do
    set_shortcut kwin "Switch to Desktop $desktop" "Meta+$desktop" "Ctrl+F$desktop" "Switch to Desktop $desktop"
    set_shortcut kwin "Window to Desktop $desktop" "Meta+Shift+$desktop" none "Window to Desktop $desktop"
done

# Keep Plasma's existing Meta launcher shortcut. It is the KDE-native
# equivalent and avoids taking Meta+Space from another component.
skip "Application launcher remains on Plasma's existing Meta shortcut"
warn "Meta+Enter, Meta+E, and Meta+B remain manual until application-service shortcuts can be applied reliably across Plasma installations."

if ! is_dry_run && command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KGlobalAccel /kglobalaccel org.kde.KGlobalAccel.reconfigure >/dev/null 2>&1 || warn "Log out and back in to reload global shortcuts."
fi
