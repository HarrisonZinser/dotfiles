# Persistent Neovim sessions.
# Sourced by the loader loop in ~/.bashrc or ~/.bash_aliases.
# To pin another Neovim version on one machine, set NVIM_VERSION before the
# loader runs. Plain `nvim` uses whichever version bob has active.
: "${NVIM_VERSION:=0.13.0}"

# Persistent Neovim sessions, one for each directory name. They keep
# rust-analyzer alive after the terminal window closes. Leave with :detach
# (nvs) or prefix d (nvt). :qa stops the session.

# nvs: Neovim as a headless server. The terminal is only a UI client.
#   nvs               start or attach to the server for $PWD
#   nvs --list        list the running servers and their directories
#   nvs --kill [dir]  stop the server for dir (default $PWD) with :qa
#   nvs --prune       delete sockets whose server is gone
nvs() {
    local bin="$HOME/.local/share/bob/v$NVIM_VERSION/bin/nvim"
    case "$1" in
        --list | -l) _nvs_list "$bin"; return ;;
        --kill | -k) _nvs_kill "$bin" "${2:-$PWD}"; return ;;
        --prune | -p) _nvs_prune "$bin"; return ;;
        -*)
            echo "usage: nvs [--list | --kill [dir] | --prune]" >&2
            return 2
            ;;
    esac
    local sock
    sock="$(_nvs_sock "$PWD")"
    if ! _nvs_alive "$bin" "$sock"; then
        command rm -f "$sock"
        setsid -f "$bin" --headless --listen "$sock" >/dev/null 2>&1
        local tries=0
        until _nvs_alive "$bin" "$sock"; do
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

# The socket for a directory. The hash of the full path keeps directories with
# the same name apart.
_nvs_sock() {
    local hash
    hash="$(printf '%s' "$1" | sha256sum | cut -c1-8)"
    printf '%s/nvim-%s-%s.sock' "${XDG_RUNTIME_DIR:-/tmp}" "$(basename "$1")" "$hash"
}

_nvs_alive() {
    "$1" --server "$2" --remote-expr 1 >/dev/null 2>&1
}

# Every nvs socket, one per line. Old nvim-new-* sockets match too.
_nvs_sockets() {
    local f
    for f in "${XDG_RUNTIME_DIR:-/tmp}"/nvim-*-????????.sock; do
        [ -S "$f" ] && printf '%s\n' "$f"
    done
}

_nvs_list() {
    local bin="$1" sock dir found=0
    while IFS= read -r sock; do
        found=1
        # The socket name has only the base name, so ask the server for the path.
        if dir="$("$bin" --server "$sock" --remote-expr 'getcwd(-1, -1)' 2>/dev/null)"; then
            printf '%-50s %s\n' "${dir/#$HOME/\~}" "$(basename "$sock")"
        else
            printf '%-50s %s\n' "(stale)" "$(basename "$sock")"
        fi
    done < <(_nvs_sockets)
    [ "$found" -eq 0 ] && echo "nvs: no servers running"
    return 0
}

_nvs_kill() {
    local bin="$1" dir sock
    dir="$(cd "$2" 2>/dev/null && pwd)" || { echo "nvs: no such directory: $2" >&2; return 1; }
    sock="$(_nvs_sock "$dir")"
    if ! _nvs_alive "$bin" "$sock"; then
        echo "nvs: no server for $dir" >&2
        return 1
    fi
    # :qa, not :qa!, so unsaved changes stop the kill instead of being lost.
    "$bin" --server "$sock" --remote-send '<C-\><C-n>:qa<CR>' >/dev/null 2>&1
    local tries=0
    while _nvs_alive "$bin" "$sock"; do
        tries=$((tries + 1))
        if [ "$tries" -gt 20 ]; then
            echo "nvs: the server for $dir did not quit (unsaved changes?). Attach with nvs and save." >&2
            return 1
        fi
        sleep 0.1
    done
    command rm -f "$sock"
    echo "nvs: stopped $dir"
}

_nvs_prune() {
    local bin="$1" sock n=0
    while IFS= read -r sock; do
        if ! _nvs_alive "$bin" "$sock"; then
            command rm -f "$sock" && n=$((n + 1))
        fi
    done < <(_nvs_sockets)
    echo "nvs: removed $n stale socket(s)"
}

# nvt: Neovim in a tmux session. Starts the session or attaches to it.
nvt() {
    local bin="$HOME/.local/share/bob/v$NVIM_VERSION/bin/nvim"
    local name
    name="nvim-$(basename "$PWD" | tr '.:' '__')"
    tmux new-session -A -s "$name" "'$bin'"
}
