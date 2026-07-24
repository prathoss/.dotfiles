# Dotfiles

## Prerequisites

- Linux or macOS
- [Git](https://git-scm.com/)
- [mise](https://mise.jdx.dev/getting-started.html)
- Internet access for mise to download the configured tools
- Optional: a Nerd Font for the Starship prompt icons (the macOS bootstrap installs Monaspace)

The repository must live at `~/.dotfiles` because that path is configured as the dotfiles root.

## Apply

```sh
git clone https://github.com/prathoss/.dotfiles.git ~/.dotfiles
cd ~/.dotfiles
mise bootstrap --dry-run
mise bootstrap
```

`mise bootstrap` links the configured files, activates mise and Starship in Bash, Zsh, and Fish, and installs the tools listed in `.config/mise/config.toml`. On macOS it also installs the configured Homebrew casks.

To apply only the symlinks:

```sh
mise bootstrap dotfiles apply
```

Existing conflicting files are left untouched. Back them up first, then use `mise bootstrap dotfiles apply --force` only if they should be replaced.
