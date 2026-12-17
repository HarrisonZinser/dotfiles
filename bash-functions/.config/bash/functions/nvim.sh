# Neovim launchers and persistent sessions.
# Sourced by the loader loop in ~/.bashrc or ~/.bash_aliases.
# To pin other versions on one machine, set NVIM_NEW_VERSION or
# NVIM_ASTRO_VERSION before the loader runs.

# Neovim configs, each pinned to its own Neovim version through bob.
# The selected version stays active, so plain `nvim` uses whichever was opened last.
: "${NVIM_NEW_VERSION:=0.13.0}"
: "${NVIM_ASTRO_VERSION:=0.11.6}"
nvim-new() {
    bob use "$NVIM_NEW_VERSION" >/dev/null 2>&1
    NVIM_APPNAME=nvim-new command nvim "$@"
}
astronvim() {
    bob use "$NVIM_ASTRO_VERSION" >/dev/null 2>&1
    NVIM_APPNAME=nvim command nvim "$@"
}

# Persistent Neovim sessions, one for each directory name. They keep
# rust-analyzer alive after the terminal window closes. Both use the nvim-new
# config. Leave with :detach (nvs) or prefix d (nvt). :qa stops the session.

# nvs: Neovim as a headless server. The terminal is only a UI client.
nvs() {
    local bin="$HOME/.local/share/bob/v$NVIM_NEW_VERSION/bin/nvim"
    # The hash of the full path keeps directories with the same name apart.
    local hash
    hash="$(printf '%s' "$PWD" | sha256sum | cut -c1-8)"
    local sock="${XDG_RUNTIME_DIR:-/tmp}/nvim-new-$(basename "$PWD")-$hash.sock"
    if ! "$bin" --server "$sock" --remote-expr 1 >/dev/null 2>&1; then
        command rm -f "$sock"
        NVIM_APPNAME=nvim-new setsid -f "$bin" --headless --listen "$sock" >/dev/null 2>&1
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
    local bin="$HOME/.local/share/bob/v$NVIM_NEW_VERSION/bin/nvim"
    local name
    name="nvim-$(basename "$PWD" | tr '.:' '__')"
    tmux new-session -A -s "$name" "NVIM_APPNAME=nvim-new '$bin'"
}
