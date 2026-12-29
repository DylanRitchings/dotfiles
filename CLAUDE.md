# dotfiles

- The Linux and Mac tmux config is in the nix repo (`users/dylan/home/tmux.nix`). It uses the scripts in `bash/scripts/tmux/`. The Windows tmux config is `windows/tmux/`.
- **Never bind tmux commands behind the `C-Space` prefix.** It doesn't work for Dylan. Bind them in the root table (`bind -n`) instead.
