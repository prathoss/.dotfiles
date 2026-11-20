# Dotfiles

## Prerequisites

- Linux or macOS
- [Git](https://git-scm.com/)
- [mise](https://mise.jdx.dev/getting-started.html)
- Internet access for mise to download the configured tools
- Optional: a Nerd Font for the Starship prompt icons (the macOS bootstrap installs Monaspace)

The repository is managed at `~/.dotfiles` because that path is configured as the dotfiles root. The commands below use `mise bootstrap --from` to clone and bootstrap the repository in that location.

## Profiles

The platform is detected automatically:

- Linux loads the Linux configuration and requires a role: `admin` or `agent`.
- macOS does not recognize roles or create accounts.
- The purpose is optional: no purpose or `personal`, or `oddin`.
- `personal` and `oddin` are mutually exclusive.

The first bootstrap explicitly selects the profile. The final bootstrap hook stores the selection in the untracked, account-local file `~/.config/mise/profile.env`. Shell activation reads that file on later sessions. Edit it to change the profile; on Linux it must contain `MISE_ROLE=admin` or `MISE_ROLE=agent`.

## Bootstrap from Git

`--from` clones the repository when the target does not exist and bootstraps the configuration from that checkout. `--from-dir` keeps the checkout at the required `~/.dotfiles` path. Do not add `--yes` if sudo should remain interactive.

### Linux admin

Run this as the existing Linux administrator:

```sh
MISE_AUTO_ENV=true MISE_ENV=admin,personal mise bootstrap \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

Remove `,personal` for no purpose, or replace it with `,oddin`.

After the first apply, preview later changes with:

```sh
MISE_ENV=admin,personal mise bootstrap --dry-run
```

The admin bootstrap installs Ubuntu/Debian host prerequisites, creates the regular `agent` account and its home directory, allocates rootless-container subordinate IDs, and enables lingering for agent. It does not clone agent dotfiles, choose agent's purpose, install agent tools, or run agent bootstrap.

### Linux agent

After the admin has created the account, log in as `agent`. The agent bootstraps independently:

```sh
MISE_AUTO_ENV=true MISE_ENV=agent,personal mise bootstrap \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

Run this as the agent's login session, not through `sudo`, so `XDG_RUNTIME_DIR` and the user systemd manager are available. Remove `,personal` for no purpose, or replace it with `,oddin`.

The agent bootstrap installs rootless Docker and Docker Compose in the agent's home, then manages the agent-owned Docker user service. It performs no sudo or system-package installation.

### macOS

macOS has no role selection:

```sh
MISE_AUTO_ENV=true MISE_ENV=personal mise bootstrap \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

Omit `MISE_ENV` for no purpose, or replace `personal` with `oddin`.

Once the checkout exists, open a new shell so the account-local profile is loaded. Then use `--from` with `--update` to fast-forward the checkout and bootstrap the currently selected profile:

```sh
mise bootstrap \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles" \
  --update
```

To preview the currently selected profile after its first bootstrap:

```sh
mise bootstrap --dry-run
```

To apply only the managed symlinks and copies:

```sh
mise bootstrap dotfiles apply
```

Existing conflicting files are left untouched. Back them up first, then use `mise bootstrap dotfiles apply --force` only if they should be replaced.

## Agent password and Docker

The agent account is created without an automatic password. Set one manually from the admin account when password login is wanted:

```sh
sudo passwd agent
```

The bootstrap never prompts for, stores, or resets the password. SSH keys and remote credentials are also provisioned separately for each account.

The admin does not install `docker.io`, Docker Compose, a Docker group, or a rootful Docker daemon. It installs only host prerequisites for rootless Docker. Docker's unprivileged installer downloads the Docker client, daemon, rootless helpers, and user service into the agent's home.

An existing rootful Docker installation is not removed or disabled automatically. Rootless Docker's installer refuses to proceed while an accessible rootful daemon is running; migrate or disable that installation explicitly first.

## Git configuration

`~/.config/git/config` is a managed copy containing common Git settings and the current personal identity:

```gitconfig
[user]
    name = Michal Bradáč
    email = michal.bradac@icloud.com
```

It includes the neighboring `~/.config/git/local.config`, which is created only when missing. Edit `local.config` for account-specific identity or signing changes. It is not a dotfile target, so those edits survive later bootstraps and never appear as changes in this repository.

All profiles initially use:

```text
Michal Bradáč <michal.bradac@icloud.com>
```

Signing is disabled by default. To enable it, generate or import a separate key for the account, then uncomment and configure the signing block in `~/.config/git/local.config`:

```gitconfig
[user]
    signingKey = YOUR_KEY_ID
[commit]
    gpgSign = true
```

Export the public key and add it to the relevant Git hosting account:

```sh
gpg --armor --export <KEY_ID>
```

Interactive Bash, Zsh, and Fish **login shells** run the `post-login` mise task. After updating the checkout, run `mise dot apply` to update the shell startup blocks. If `~/.post_login` still points to the deleted script in the checkout, remove that obsolete symlink.

Reconnect over SSH to start a fresh login session, or run `mise -C "$HOME" run --skip-tools post-login` to check credentials now. Non-login shells and non-interactive SSH commands do not run the task automatically.

The `oddin` purpose checks AWS credentials and runs `aws sso login` only if the check fails. For any purpose, a configured `user.signingKey` triggers a test signature; GPG handles the passphrase prompt and its cache. Neither step unlocks a desktop keyring.

Clear the GPG agent cache manually with:

```sh
gpgconf --kill gpg-agent
```
