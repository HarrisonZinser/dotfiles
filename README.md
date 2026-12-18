# dotfiles

Personal editor and terminal configs managed with [GNU Stow](https://www.gnu.org/software/stow/).
Shell (`bash`) and `git` configs are intentionally kept out of this repo so machine-specific paths and credentials stay local.

## Packages

- `mise` — `~/.config/mise`, the command line tools and their pinned versions
- `nvim` — `~/.config/nvim`
- `tmux` — `~/.tmux.conf`
- `kitty` — `~/.config/kitty`
- `starship` — `~/.config/starship.toml`
- `bash-functions` — `~/.config/bash/functions/*.sh`, shared shell functions (no secrets, no machine paths)

## Bootstrap on a new machine

```bash
git clone <repo-url> ~/.dotfiles
~/.dotfiles/setup.sh
```

`setup.sh` works on macOS and Linux and is safe to run again. It links every config with stow and installs:

- Neovim, tmux, starship and other command line tools with [mise](https://mise.jdx.dev), at the versions pinned in
  `mise/.config/mise/config.toml`
- kitty and the font: with Homebrew on macOS (current release), as direct downloads on Linux (versions set at the top of
  the script, skipped if there is no display)
- the tmux plugins

Linux needs a few packages first (Ubuntu/Debian: `sudo apt install build-essential curl git stow xz-utils`).

It also adds a marked block with these lines and the [function loader](#shell-functions) to your bash or zsh rc file. If
the file already has that block, or loads mise or starship some other way, it is left alone:

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"   # macOS only
export PATH="$HOME/.local/bin:$PATH"
eval "$(mise activate bash)"                # before starship
eval "$(starship init bash)"
```

To change a tool version, edit the mise config, run `mise install` and commit. Other machines: pull, then `mise install`.

## Managing packages

```bash
cd ~/.dotfiles
stow -t ~ nvim            # link one package
stow -t ~ -D kitty        # unlink one package
stow -t ~ -R nvim         # restow after adding/moving files
```

## Shell functions

`.bashrc` and `.zshrc` stay out of this repo. The `bash-functions` package holds only functions that are safe to share. `setup.sh` links it and adds this loader to your rc file:

```bash
for _f in "$HOME"/.config/bash/functions/*.sh; do
    [ -r "$_f" ] && . "$_f"
done
unset _f
```

- `nvim.sh` — `nvs` (headless Neovim server, reattach with `nvs`), `nvt` (Neovim in tmux)
