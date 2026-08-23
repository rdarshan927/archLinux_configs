# Tokyo Night theme

`palette.conf` is the single source of truth for this theme. Running
`../../scripts/apply-theme.sh tokyo-night` generates the KDE color scheme,
Kitty colors, a minimal Starship prompt, a minimal Fastfetch configuration, and
a btop theme in their XDG locations. Generated files should not be edited
directly because the next run will reproduce them from the palette.

No wallpaper is included yet. A future, appropriately licensed wallpaper can
be stored in this directory and applied by extending `apply-theme.sh`.
