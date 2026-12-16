# dotfiles

Personal editor and terminal configs managed with [GNU Stow](https://www.gnu.org/software/stow/).
Shell (`bash`) and `git` configs are intentionally kept out of this repo so machine-specific paths and credentials stay local.

## Packages

- `nvim` — `~/.config/nvim`
- `tmux` — `~/.tmux.conf`
- `kitty` — `~/.config/kitty`
- `ghostty` — `~/.config/ghostty`
- `starship` — `~/.config/starship.toml`
- `bash-functions` — `~/.config/bash/functions/*.sh`, shared shell functions (no secrets, no machine paths)

## Bootstrap on a new machine

```bash
# 1. Install stow (Ubuntu/Debian: sudo apt install stow, macOS: brew install stow)
git clone <repo-url> ~/dotfiles
cd ~/dotfiles

# 2. Symlink the tools you want on this machine
stow nvim tmux kitty ghostty starship

# 3. Install tmux plugin manager (then press prefix + I inside tmux to install plugins)
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

## Managing packages

```bash
cd ~/dotfiles
stow nvim            # link one package
stow -D kitty        # unlink one package
stow -R nvim         # restow after adding/moving files
```

## Shell functions

`.bashrc` stays out of this repo. The `bash-functions` package holds only functions that are safe to share. Add this loader to `~/.bashrc` or `~/.bash_aliases` on each machine:

```bash
for _f in "$HOME"/.config/bash/functions/*.sh; do
    [ -r "$_f" ] && . "$_f"
done
unset _f
```

- `nvim.sh` — `nvim-new`, `astronvim`, `nvs` (headless Neovim server, reattach with `nvs`), `nvt` (Neovim in tmux)
