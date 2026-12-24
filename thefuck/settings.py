# The Fuck settings file
# See https://github.com/nvbn/thefuck#settings

# Exclude fix_file: with $EDITOR set, bash's "/bin/sh: line 1: ..." error on
# Arch matches fix_file (priority 1000) and hijacks unknown-command typos
# (no_command, priority 3000) into opening /bin/sh in the editor.
exclude_rules = ['fix_file']

# Prompt before running the fix (Enter to run, Up/Down to cycle, Ctrl+C to abort).
# Use `fuck -y` to run the top suggestion immediately.
require_confirmation = True

# Replace the mistyped command in shell history (handled by fish/functions/fuck.fish).
alter_history = True

# Command timeout in seconds.
wait_command = 3
wait_slow_command = 15

# Keep more close matches for typo cycling with Up/Down.
num_close_matches = 5

# Favor sudo and pacman fixes when multiple rules apply.
priority = {'sudo': 100, 'pacman': 100}

# Show ANSI colors in interactive confirmation prompts.
no_colors = False
