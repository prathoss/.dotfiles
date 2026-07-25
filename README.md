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

## GPG commit signing

Generate a key and find its long ID:

```sh
gpg --full-gen-key
gpg --list-secret-keys --keyid-format LONG michal.bradac@icloud.com
```

Set the resulting key ID as `user.signingkey` in `.config/git/config`.

```sh
git config --global user.signingkey <KEY_ID>
```

Then export the public key and add it to GitHub under **Settings → SSH and GPG keys**:

```sh
gpg --armor --export <KEY_ID>
```

Verify that signing and the passphrase prompt work:

```sh
printf test | gpg --local-user <KEY_ID> --clearsign >/dev/null
```

The bootstrap installs GnuPG, starts `gpg-agent` on Linux, sets `GPG_TTY`, and runs `~/.post_login` once per login session to cache the Git signing key passphrase. It links `.gnupg/gpg-agent.conf` with a one-year cache lifetime and reloads the agent automatically.

Clear the agent cache manually with:

```sh
gpgconf --kill gpg-agent
```

Locking or suspending does not clear the cached passphrase; stopping the agent or shutting down does.
