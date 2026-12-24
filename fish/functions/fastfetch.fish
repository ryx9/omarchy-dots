function fastfetch --description "Responsive fastfetch wrapper that adapts layout and logo to terminal size"
    # Pass through directly whenever explicit flags or custom config/logo are supplied.
    if test (count $argv) -gt 0
        command fastfetch $argv
        return
    end

    set -l cols $COLUMNS
    set -l rows $LINES
    if test -z "$cols" -o "$cols" = 0
        set cols (tput cols 2>/dev/null; or echo 80)
    end
    if test -z "$rows" -o "$rows" = 0
        set rows (tput lines 2>/dev/null; or echo 24)
    end

    set -l cfg_dir "$HOME/.config/fastfetch"

    if test "$cols" -ge 88 -a "$rows" -ge 23
        set -l logos $cfg_dir/logos/*.txt
        if test (count $logos) -gt 0
            set -l idx (math (random) % (count $logos) + 1)
            command fastfetch -c "$cfg_dir/config.jsonc" --logo $logos[$idx]
        else
            command fastfetch -c "$cfg_dir/config.jsonc"
        end
    else if test "$cols" -ge 50 -a "$rows" -ge 25
        set -l logos $cfg_dir/logos/mini/*.txt
        # Center mini logo over the ~50-col compact card (or slightly narrower panes).
        set -l pad (math "max(0, min(14, floor((min($cols, 50) - 22) / 2)))")
        if test (count $logos) -gt 0
            set -l idx (math (random) % (count $logos) + 1)
            command fastfetch -c "$cfg_dir/compact.jsonc" --logo $logos[$idx] --logo-padding-left $pad
        else
            command fastfetch -c "$cfg_dir/compact.jsonc" --logo-padding-left $pad
        end
    else
        command fastfetch -c "$cfg_dir/micro.jsonc"
    end
end
