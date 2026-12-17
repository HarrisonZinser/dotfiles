# Persistent Neovim sessions.
# Sourced by the loader loop in ~/.bashrc or ~/.bash_aliases.
# To pin another Neovim version on one machine, set NVIM_VERSION before the
# loader runs. Plain `nvim` uses whichever version bob has active.
: "${NVIM_VERSION:=0.13.0}"

# Persistent Neovim sessions, one for each directory name. They keep
# rust-analyzer alive after the terminal window closes. Leave with :detach
# (nvs) or prefix d (nvt). :qa stops the session.

# nvs: Neovim as a headless server. The terminal is only a UI client.
nvs() {
    local bin="$HOME/.local/share/bob/v$NVIM_VERSION/bin/nvim"
    # The hash of the full path keeps directories with the same name apart.
    local hash
    hash="$(printf '%s' "$PWD" | sha256sum | cut -c1-8)"
    local sock="${XDG_RUNTIME_DIR:-/tmp}/nvim-$(basename "$PWD")-$hash.sock"
    if ! "$bin" --server "$sock" --remote-expr 1 >/dev/null 2>&1; then
        command rm -f "$sock"
        setsid -f "$bin" --headless --listen "$sock" >/dev/null 2>&1
        local tries=0
        until "$bin" --server "$sock" --remote-expr 1 >/dev/null 2>&1; do
            tries=$((tries + 1))
            if [ "$tries" -gt 100 ]; then
                echo "nvs: the server did not start" >&2
                return 1
            fi
            sleep 0.1
        done
    fi
    "$bin" --server "$sock" --remote-ui
    # The server cannot reach this terminal after the detach, so clear the kitty
    # user var here. With it set, kitty would keep passing ctrl+hjkl to the shell.
    [ -n "$KITTY_WINDOW_ID" ] && printf '\033]1337;SetUserVar=IS_NVIM\007'
}

# nvt: Neovim in a tmux session. Starts the session or attaches to it.
nvt() {
    local bin="$HOME/.local/share/bob/v$NVIM_VERSION/bin/nvim"
    local name
    name="nvim-$(basename "$PWD" | tr '.:' '__')"
    tmux new-session -A -s "$name" "'$bin'"
}
