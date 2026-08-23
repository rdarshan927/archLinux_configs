#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
KDE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

command -v kwriteconfig6 >/dev/null 2>&1 || die "kwriteconfig6 is required to select a KDE theme."
command -v kreadconfig6 >/dev/null 2>&1 || die "kreadconfig6 is required to inspect the KDE theme."

usage() {
    printf 'Usage: %s <theme> [--dry-run]\n' "${0##*/}"
}

theme="${1:-}"
[[ -n "$theme" && "$theme" != -* ]] || { usage >&2; exit 2; }
shift
while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1; export DRY_RUN ;;
        *) usage >&2; die "Unknown option: $1" ;;
    esac
    shift
done

theme_dir="$KDE_DIR/themes/$theme"
palette="$theme_dir/palette.conf"
[[ -r "$palette" ]] || die "Unknown or incomplete theme: $theme"
# Repository-controlled palette assignments are the single color source.
# shellcheck disable=SC1090
source "$palette"

[[ "${KDE_COLOR_SCHEME:-}" =~ ^[A-Za-z0-9_-]+$ ]] || die "Invalid KDE_COLOR_SCHEME in $palette"

required_colors=(BACKGROUND BACKGROUND_ALT FOREGROUND MUTED BLUE CYAN GREEN MAGENTA RED YELLOW SELECTION)
for color_name in "${required_colors[@]}"; do
    [[ "${!color_name:-}" =~ ^#[0-9A-Fa-f]{6}$ ]] || die "Invalid $color_name in $palette"
done

rgb() {
    local hex="${1#\#}"
    printf '%d,%d,%d' "$((16#${hex:0:2}))" "$((16#${hex:2:2}))" "$((16#${hex:4:2}))"
}

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/arch-config-theme.XXXXXX")"
trap 'rm -rf -- "$work_dir"' EXIT

cat >"$work_dir/$KDE_COLOR_SCHEME.colors" <<EOF
[ColorEffects:Disabled]
Color=$(rgb "$MUTED")
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[Colors:Button]
BackgroundAlternate=$(rgb "$BACKGROUND_ALT")
BackgroundNormal=$(rgb "$BACKGROUND_ALT")
DecorationFocus=$(rgb "$BLUE")
DecorationHover=$(rgb "$CYAN")
ForegroundActive=$(rgb "$CYAN")
ForegroundInactive=$(rgb "$MUTED")
ForegroundLink=$(rgb "$BLUE")
ForegroundNegative=$(rgb "$RED")
ForegroundNeutral=$(rgb "$YELLOW")
ForegroundNormal=$(rgb "$FOREGROUND")
ForegroundPositive=$(rgb "$GREEN")
ForegroundVisited=$(rgb "$MAGENTA")

[Colors:Selection]
BackgroundAlternate=$(rgb "$BLUE")
BackgroundNormal=$(rgb "$SELECTION")
DecorationFocus=$(rgb "$BLUE")
DecorationHover=$(rgb "$CYAN")
ForegroundNormal=$(rgb "$FOREGROUND")

[Colors:Complementary]
BackgroundNormal=$(rgb "$BACKGROUND_ALT")
DecorationFocus=$(rgb "$BLUE")
DecorationHover=$(rgb "$CYAN")
ForegroundNormal=$(rgb "$FOREGROUND")

[Colors:Tooltip]
BackgroundNormal=$(rgb "$BACKGROUND_ALT")
ForegroundNormal=$(rgb "$FOREGROUND")

[Colors:View]
BackgroundAlternate=$(rgb "$BACKGROUND_ALT")
BackgroundNormal=$(rgb "$BACKGROUND")
DecorationFocus=$(rgb "$BLUE")
DecorationHover=$(rgb "$CYAN")
ForegroundActive=$(rgb "$CYAN")
ForegroundInactive=$(rgb "$MUTED")
ForegroundLink=$(rgb "$BLUE")
ForegroundNegative=$(rgb "$RED")
ForegroundNeutral=$(rgb "$YELLOW")
ForegroundNormal=$(rgb "$FOREGROUND")
ForegroundPositive=$(rgb "$GREEN")
ForegroundVisited=$(rgb "$MAGENTA")

[Colors:Window]
BackgroundAlternate=$(rgb "$BACKGROUND_ALT")
BackgroundNormal=$(rgb "$BACKGROUND")
DecorationFocus=$(rgb "$BLUE")
DecorationHover=$(rgb "$CYAN")
ForegroundActive=$(rgb "$CYAN")
ForegroundInactive=$(rgb "$MUTED")
ForegroundLink=$(rgb "$BLUE")
ForegroundNegative=$(rgb "$RED")
ForegroundNeutral=$(rgb "$YELLOW")
ForegroundNormal=$(rgb "$FOREGROUND")
ForegroundPositive=$(rgb "$GREEN")
ForegroundVisited=$(rgb "$MAGENTA")

[General]
ColorScheme=$KDE_COLOR_SCHEME
Name=$THEME_NAME
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground=$(rgb "$BACKGROUND_ALT")
activeBlend=$(rgb "$BLUE")
activeForeground=$(rgb "$FOREGROUND")
inactiveBackground=$(rgb "$BACKGROUND")
inactiveBlend=$(rgb "$MUTED")
inactiveForeground=$(rgb "$MUTED")
EOF

cat >"$work_dir/kitty.conf" <<EOF
# Generated from themes/$theme/palette.conf. Do not edit this installed file.
background $BACKGROUND
foreground $FOREGROUND
selection_background $SELECTION
selection_foreground $FOREGROUND
cursor $FOREGROUND
cursor_text_color $BACKGROUND
url_color $CYAN
active_border_color $BLUE
inactive_border_color $BACKGROUND_ALT
color0 $BACKGROUND_ALT
color1 $RED
color2 $GREEN
color3 $YELLOW
color4 $BLUE
color5 $MAGENTA
color6 $CYAN
color7 $FOREGROUND
color8 $MUTED
color9 $RED
color10 $GREEN
color11 $YELLOW
color12 $BLUE
color13 $MAGENTA
color14 $CYAN
color15 $FOREGROUND
EOF

cat >"$work_dir/fastfetch.jsonc" <<'EOF'
{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": { "type": "small", "padding": { "right": 2 } },
  "display": { "separator": "  " },
  "modules": [
    "title", "separator", "os", "de", "kernel", "uptime", "shell",
    "terminal", "cpu", "gpu", "memory"
  ]
}
EOF

cat >"$work_dir/starship.toml" <<EOF
# Generated from themes/$theme/palette.conf. Do not edit this installed file.
format = """\
\$username\
\$hostname\
\$directory\
\$git_branch\
\$git_status\
\$line_break\
\$character"""
right_format = "\$cmd_duration"
add_newline = false
palette = "tokyo_night"

[palettes.tokyo_night]
background = "$BACKGROUND"
foreground = "$FOREGROUND"
muted = "$MUTED"
blue = "$BLUE"
cyan = "$CYAN"
green = "$GREEN"
magenta = "$MAGENTA"
red = "$RED"
yellow = "$YELLOW"

[username]
show_always = false
style_user = "bold cyan"
format = "[\$user](\$style)"

[hostname]
ssh_only = true
style = "bold magenta"
format = "[@\$hostname ](\$style)"

[directory]
style = "bold blue"
truncation_length = 3
truncate_to_repo = false
read_only = " 󰌾"
format = "[\$path](\$style)[\$read_only](\$read_only_style) "

[git_branch]
symbol = " "
style = "magenta"
format = "[\$symbol\$branch](\$style) "

[git_status]
style = "yellow"
format = "[\$all_status\$ahead_behind](\$style)"

[character]
success_symbol = "[❯](bold green)"
error_symbol = "[❯](bold red)"
vimcmd_symbol = "[❮](bold cyan)"

[cmd_duration]
min_time = 2000
style = "muted"
format = "[took \$duration](\$style)"
EOF

cat >"$work_dir/btop.theme" <<EOF
# Generated from themes/$theme/palette.conf. Do not edit this installed file.
theme[main_bg]="$BACKGROUND"
theme[main_fg]="$FOREGROUND"
theme[title]="$BLUE"
theme[hi_fg]="$CYAN"
theme[selected_bg]="$SELECTION"
theme[selected_fg]="$FOREGROUND"
theme[inactive_fg]="$MUTED"
theme[graph_text]="$FOREGROUND"
theme[meter_bg]="$BACKGROUND_ALT"
theme[proc_misc]="$MAGENTA"
theme[cpu_box]="$BLUE"
theme[mem_box]="$MAGENTA"
theme[net_box]="$CYAN"
theme[proc_box]="$GREEN"
theme[div_line]="$MUTED"
theme[temp_start]="$GREEN"
theme[temp_mid]="$YELLOW"
theme[temp_end]="$RED"
theme[cpu_start]="$CYAN"
theme[cpu_mid]="$BLUE"
theme[cpu_end]="$MAGENTA"
theme[free_start]="$BLUE"
theme[free_mid]="$CYAN"
theme[free_end]="$GREEN"
theme[cached_start]="$MAGENTA"
theme[cached_mid]="$BLUE"
theme[cached_end]="$CYAN"
theme[available_start]="$GREEN"
theme[available_mid]="$CYAN"
theme[available_end]="$BLUE"
theme[used_start]="$YELLOW"
theme[used_mid]="$MAGENTA"
theme[used_end]="$RED"
theme[download_start]="$CYAN"
theme[download_mid]="$BLUE"
theme[download_end]="$MAGENTA"
theme[upload_start]="$GREEN"
theme[upload_mid]="$YELLOW"
theme[upload_end]="$RED"
EOF

install_generated() {
    local source_file="$1" destination="$2"
    if [[ -f "$destination" && ! -L "$destination" ]] && cmp -s "$source_file" "$destination"; then
        skip "$destination is already current"
        return 0
    fi
    backup_file "$destination"
    if is_dry_run; then
        printf '[DRY RUN] Generate %s\n' "$destination"
        return 0
    fi
    mkdir -p -- "$(dirname -- "$destination")"
    install -m 0644 -- "$source_file" "$destination"
    ok "Generated $destination"
}

set_btop_theme() {
    local destination="${XDG_CONFIG_HOME:-$HOME/.config}/btop/btop.conf"
    local generated="$work_dir/btop.conf"
    if [[ -f "$destination" && ! -L "$destination" ]]; then
        awk -v selected="$theme" '
            BEGIN { changed=0 }
            /^color_theme[[:space:]]*=/ && !changed { print "color_theme = \"" selected "\""; changed=1; next }
            { print }
            END { if (!changed) print "color_theme = \"" selected "\"" }
        ' "$destination" >"$generated"
    else
        printf 'color_theme = "%s"\n' "$theme" >"$generated"
    fi
    install_generated "$generated" "$destination"
}

log "Applying $THEME_NAME theme assets"
install_generated "$work_dir/$KDE_COLOR_SCHEME.colors" "${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/$KDE_COLOR_SCHEME.colors"
install_generated "$work_dir/kitty.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/themes/current.conf"
install_generated "$work_dir/fastfetch.jsonc" "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/config.jsonc"
install_generated "$work_dir/starship.toml" "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
install_generated "$work_dir/btop.theme" "${XDG_CONFIG_HOME:-$HOME/.config}/btop/themes/$theme.theme"
set_btop_theme

kdeglobals="${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals"
current_scheme="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme 2>/dev/null || true)"
if [[ "$current_scheme" == "$KDE_COLOR_SCHEME" ]]; then
    skip "KDE color scheme is already $THEME_NAME"
else
    backup_file "$kdeglobals"
    if is_dry_run; then
        printf '[DRY RUN] Select KDE color scheme %s\n' "$KDE_COLOR_SCHEME"
    else
        kwriteconfig6 --file kdeglobals --group General --key ColorScheme "$KDE_COLOR_SCHEME"
        ok "Selected KDE color scheme $THEME_NAME"
    fi
fi
