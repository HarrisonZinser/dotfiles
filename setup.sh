#!/usr/bin/env bash
# Set up a new machine (macOS or Linux): install the tools, link the configs.
# Safe to run again: it skips what is already there. Run it again after pulling new
# tool versions.
# Must work in bash 3.2, which is what macOS ships.
set -euo pipefail

# Command line tools are pinned in mise/.config/mise/config.toml.
# These two are only for Linux. On macOS, Homebrew installs the current release.
KITTY_VERSION=0.51.1
NERD_FONT_VERSION=3.5.1

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES="mise nvim tmux kitty starship bash-functions"
OS="$(uname -s)"

step() { printf '\n==> %s\n' "$*"; }
die() { printf 'setup: %s\n' "$*" >&2; exit 1; }

load_brew() {
    local b
    command -v brew >/dev/null 2>&1 && return
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then
            eval "$("$b" shellenv)"
            return
        fi
    done
    return 1
}

install_brew() {
    load_brew && return
    step "Installing Homebrew"
    local script
    script="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    /bin/bash -c "$script"
    load_brew || die "Homebrew was installed, but brew was not found"
}

install_linux_mise() {
    command -v mise >/dev/null 2>&1 && return
    step "Installing mise"
    local script
    script="$(curl -fsSL https://mise.run)"
    sh -c "$script"
}

install_linux_kitty() {
    local app="$HOME/.local/kitty.app" menu="$HOME/.local/share/applications"
    if [ -x "$app/bin/kitty" ]; then
        # Prints "kitty <version> created by ..."
        case "$("$app/bin/kitty" --version)" in "kitty $KITTY_VERSION "*) return ;; esac
    elif command -v kitty >/dev/null 2>&1; then
        step "kitty was not installed by this script, leaving it alone"
        return
    fi
    step "Installing kitty $KITTY_VERSION"
    local script
    script="$(curl -fsSL https://sw.kovidgoyal.net/kitty/installer.sh)"
    sh -c "$script" sh launch=n "installer=version-$KITTY_VERSION"

    # Put it on PATH and in the application menu
    mkdir -p "$HOME/.local/bin" "$menu"
    ln -sf "$app/bin/kitty" "$app/bin/kitten" "$HOME/.local/bin/"
    sed -e "s|^Icon=kitty|Icon=$app/share/icons/hicolor/256x256/apps/kitty.png|" \
        -e "s|^TryExec=kitty|TryExec=$app/bin/kitty|" \
        -e "s|^Exec=kitty|Exec=$app/bin/kitty|" \
        "$app/share/applications/kitty.desktop" >"$menu/kitty.desktop"
}

install_linux_font() {
    local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
    # .version is written below, the font files do not say which release they are from
    if [ "$(cat "$dir/.version" 2>/dev/null)" = "$NERD_FONT_VERSION" ]; then return; fi
    step "Installing JetBrainsMono Nerd Font $NERD_FONT_VERSION"
    local tmp
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/font.tar.xz" \
        "https://github.com/ryanoasis/nerd-fonts/releases/download/v$NERD_FONT_VERSION/JetBrainsMono.tar.xz"
    mkdir "$tmp/font"
    tar -xJf "$tmp/font.tar.xz" -C "$tmp/font"
    echo "$NERD_FONT_VERSION" >"$tmp/font/.version"
    mkdir -p "$(dirname "$dir")"
    rm -rf "$dir"
    mv "$tmp/font" "$dir"
    rm -rf "$tmp"
    if command -v fc-cache >/dev/null 2>&1; then fc-cache -f "$dir"; fi
}

link_configs() {
    step "Linking configs"
    # Without a real ~/.config, stow would link the whole directory into this repo
    mkdir -p "$HOME/.config"
    # shellcheck disable=SC2086 # one word per package
    stow --dir="$DOTFILES" --target="$HOME" $PACKAGES ||
        die "stow found existing files. Move them away, then run this again."
}

install_tools() {
    step "Installing command line tools"
    # From $HOME, so a project's own mise config does not apply
    mise -C "$HOME" install
}

install_tmux_plugins() {
    step "Installing tmux plugins"
    local tpm="$HOME/.tmux/plugins/tpm"
    [ -d "$tpm" ] || git clone --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
    mise -C "$HOME" exec -- "$tpm/bin/install_plugins" ||
        die "some tmux plugins failed to install, run this again"
}

# Adds one marked block to the rc file. Only that file is checked: the others may not be
# read by this shell, or only at login.
setup_shell() {
    local shell rc
    shell="$(basename "${SHELL:-}")"
    case "$shell" in
        zsh) rc="${ZDOTDIR:-$HOME}/.zshrc" ;;
        # Terminals on macOS start login shells, and bash then skips .bashrc
        bash) if [ "$OS" = Darwin ]; then rc="$HOME/.bash_profile"; else rc="$HOME/.bashrc"; fi ;;
        *)
            step "Shell is not bash or zsh, skipping the rc file (see README)"
            return
            ;;
    esac
    step "Setting up $rc"
    if [ -f "$rc" ]; then
        if grep -qF '# >>> dotfiles >>>' "$rc"; then
            echo "already set up"
            return
        fi
        if grep -qE '^[^#]*(mise activate|starship init)' "$rc"; then
            echo "it already loads mise or starship, leaving it alone (the README lists the lines it needs)"
            return
        fi
    fi
    {
        printf '\n# >>> dotfiles >>>\n'
        # shellcheck disable=SC2016 # the rc file expands this, not this script
        if [ "$OS" = Darwin ]; then printf 'eval "$(%s shellenv)"\n' "$(command -v brew)"; fi
        # mise before starship, which it puts on PATH
        cat <<EOF
export PATH="\$HOME/.local/bin:\$PATH"
eval "\$(mise activate $shell)"
eval "\$(starship init $shell)"
for _f in "\$HOME"/.config/bash/functions/*.sh; do
    [ -r "\$_f" ] && . "\$_f"
done
unset _f
# <<< dotfiles <<<
EOF
    } >>"$rc"
    echo "added the dotfiles block"
}

need() {
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || die "install $cmd first"
    done
}

export PATH="$HOME/.local/bin:$PATH"

case "$OS" in
    Darwin)
        need curl git
        install_brew
        step "Installing Homebrew packages"
        brew bundle install --no-upgrade --file="$DOTFILES/Brewfile"
        ;;
    Linux)
        need curl git stow xz cc
        install_linux_mise
        if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
            install_linux_kitty
            install_linux_font
        else
            step "No display found, skipping kitty and the font"
        fi
        ;;
    *) die "unsupported system: $OS" ;;
esac

link_configs
install_tools
install_tmux_plugins
setup_shell

cat <<'DONE'

Done. Left to do by hand:
  - Open a new terminal, so the shell loads the new tools
  - Start nvim once, so it installs its plugins and language servers
  - For Rust: install rustup, then run `rustup component add rust-analyzer`
DONE
