# Persistent Neovim sessions.
# Sourced by the loader loop in ~/.bashrc, ~/.bash_aliases or ~/.zshrc.
# Works in bash and zsh, on Linux and macOS. Uses the nvim on PATH.

# Persistent Neovim sessions, one for each directory name. They keep
# rust-analyzer alive after the terminal window closes. Leave with :detach
# (nvs) or prefix d (nvt). :qa stops the session.

# nvs: Neovim as a headless server. The terminal is only a UI client.
#   nvs               start or attach to the server for $PWD
#   nvs --list        list the running servers and their directories
#   nvs --kill [dir]  stop the server for dir (default $PWD) with :qa
#   nvs --prune       delete sockets whose server is gone
nvs() {
    case "$1" in
        --list | -l) _nvs_list; return ;;
        --kill | -k) _nvs_kill "${2:-$PWD}"; return ;;
        --prune | -p) _nvs_prune; return ;;
        -*)
            echo "usage: nvs [--list | --kill [dir] | --prune]" >&2
            return 2
            ;;
    esac
    local sock
    sock="$(_nvs_sock "$PWD")"
    if ! _nvs_alive "$sock"; then
        command rm -f "$sock"
        _nvs_detach nvim --headless --listen "$sock" >/dev/null 2>&1
        local tries=0
        until _nvs_alive "$sock"; do
            tries=$((tries + 1))
            if [ "$tries" -gt 100 ]; then
                echo "nvs: the server did not start" >&2
                return 1
            fi
            sleep 0.1
        done
    fi
    command nvim --server "$sock" --remote-ui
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

# Run a command in its own session, so closing the terminal does not stop it.
# macOS has no setsid command, but its perl can make the same system call.
_nvs_detach() {
    if command -v setsid >/dev/null 2>&1; then
        setsid -f "$@"
    else
        perl -MPOSIX=setsid -e 'fork && exit; setsid; exec @ARGV or exit 127' -- "$@"
    fi
}

_nvs_alive() {
    command nvim --server "$1" --remote-expr 1 >/dev/null 2>&1
}

# Every nvs socket, one per line. Old nvim-new-* sockets match too.
_nvs_sockets() {
    local f
    # By default zsh stops with an error when a glob matches nothing.
    [ -n "$ZSH_VERSION" ] && setopt local_options null_glob
    for f in "${XDG_RUNTIME_DIR:-/tmp}"/nvim-*-????????.sock; do
        [ -S "$f" ] && printf '%s\n' "$f"
    done
}

_nvs_list() {
    local sock dir found=0
    while IFS= read -r sock; do
        found=1
        # The socket name has only the base name, so ask the server for the path.
        if dir="$(command nvim --server "$sock" --remote-expr 'getcwd(-1, -1)' 2>/dev/null)"; then
            printf '%-50s %s\n' "${dir/#$HOME/\~}" "$(basename "$sock")"
        else
            printf '%-50s %s\n' "(stale)" "$(basename "$sock")"
        fi
    done < <(_nvs_sockets)
    [ "$found" -eq 0 ] && echo "nvs: no servers running"
    return 0
}

_nvs_kill() {
    local dir sock
    dir="$(cd "$1" 2>/dev/null && pwd)" || { echo "nvs: no such directory: $1" >&2; return 1; }
    sock="$(_nvs_sock "$dir")"
    if ! _nvs_alive "$sock"; then
        echo "nvs: no server for $dir" >&2
        return 1
    fi
    # :qa, not :qa!, so unsaved changes stop the kill instead of being lost.
    command nvim --server "$sock" --remote-send '<C-\><C-n>:qa<CR>' >/dev/null 2>&1
    local tries=0
    while _nvs_alive "$sock"; do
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
    local sock n=0
    while IFS= read -r sock; do
        if ! _nvs_alive "$sock"; then
            command rm -f "$sock" && n=$((n + 1))
        fi
    done < <(_nvs_sockets)
    echo "nvs: removed $n stale socket(s)"
}

# nvt: Neovim in a tmux session. Starts the session or attaches to it.
nvt() {
    local name
    name="nvim-$(basename "$PWD" | tr '.:' '__')"
    tmux new-session -A -s "$name" nvim
}
