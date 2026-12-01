if status is-interactive; and set -q KITTY_WINDOW_ID
    bind \e\[1\;2D begin-selection backward-char
    bind \e\[1\;2C begin-selection forward-char
end
