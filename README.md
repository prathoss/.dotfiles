# Dotfiles

## Prerequisites

- Linux or macOS
- [Git](https://git-scm.com/)
- [mise](https://mise.jdx.dev/getting-started.html) 2026.11.10 or newer
- Internet access for mise to download the configured tools
- Optional: a Nerd Font for the Starship prompt icons (the macOS bootstrap installs Monaspace)

The repository is managed at `~/.dotfiles` because that path is configured as the dotfiles root. The commands below use `mise bootstrap --from` to clone and bootstrap the repository in that location.

## Profiles

The platform is detected automatically:

- Linux loads the Linux configuration and requires a role: `admin` or `agent`.
- macOS does not recognize roles or create accounts.
- The purpose is optional: no purpose or `personal`, or `oddin`.
- `personal` and `oddin` are mutually exclusive.

Pass `-E` and `--save-env` on the first bootstrap to store the selection in `~/.config/mise/miserc.local.toml`. Later shells and bootstraps read it without an exported `MISE_ENV`. The selected configs supply `MISE_ROLE`, `MISE_PURPOSE`, and the agent's `~/bin` path through mise activation. To change profiles, repeat bootstrap with the new selection. `--save-env` writes **before** hooks run: if validation rejects a selection, correct it with `-E` and `--save-env`.

### Migrating an existing account

Before updating an installation that uses `~/.config/mise/profile.env`, run this **with the old checkout still active**, in a shell where the old profile is loaded:

```sh
printf 'Current selection: %s\n' "${MISE_ENV:-<none>}"
if [ -n "${MISE_ENV:-}" ]; then
  mise -E "$MISE_ENV" bootstrap --only final-hook --save-env
fi
mise dot unapply '~/.bashrc/config_env' '~/.zshrc/config_env' '~/.config/fish/config.fish/config_env'
```

Removing a declaration does not remove a previously installed shell block. If you already updated, remove just the `mise:config_env` marker blocks from those three startup files, then bootstrap with the role and purpose recorded in `profile.env`. On agent accounts, move any existing `~/.docker/cli-plugins/docker-compose` binary to a backup **outside** the plugin directory before applying the new launcher. After bootstrap, open a fresh login session and check `mise config ls` before deleting the obsolete `profile.env`.

## Bootstrap from Git

`--from` clones the repository when the target does not exist and bootstraps the configuration from that checkout. `--from-dir` keeps the checkout at the required `~/.dotfiles` path. Do not add `--yes` if sudo should remain interactive.

### Linux admin

Run this as the existing Linux administrator:

```sh
mise -E admin,personal bootstrap --save-env \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

Remove `,personal` for no purpose, or replace it with `,oddin`.

After the first apply, preview later changes with:

```sh
mise bootstrap --dry-run
```

The admin bootstrap installs Ubuntu/Debian host prerequisites, creates the regular `agent` account and its home directory, allocates rootless-container subordinate IDs, and enables lingering for agent. It does not clone agent dotfiles, choose agent's purpose, install agent tools, or run agent bootstrap.

### Linux agent

After the admin has created the account, log in as `agent`. The agent bootstraps independently:

```sh
mise -E agent,personal bootstrap --save-env \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

Run this as the agent's login session, not through `sudo`, so `XDG_RUNTIME_DIR` and the user systemd manager are available. Remove `,personal` for no purpose, or replace it with `,oddin`.

The agent bootstrap installs rootless Docker, manages its user service, and installs the `docker-compose` mise tool. Docker discovers the tool through a managed launcher at `~/.docker/cli-plugins/docker-compose`. Check with `docker compose version`. No sudo or system-package installation runs as the agent.

### macOS

macOS has no role selection:

```sh
mise -E personal bootstrap --save-env \
  --from https://github.com/prathoss/.dotfiles.git \
  --from-dir "$HOME/.dotfiles"
```

For no purpose on a fresh Mac, omit both `-E personal` and `--save-env`. To clear a previously saved purpose, remove the `env` key from `~/.config/mise/miserc.local.toml`. For the work profile, replace `personal` with `oddin`.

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

All profiles link `~/.agents` directly to `~/.dotfiles/.agents`, so new skills are available without another apply. If `~/.agents` is an existing directory, move it to a backup first, then run `mise dot apply '~/.agents'`. Review any local-only files in the backup before restoring them: writes through the new link change the checkout.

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

It includes the neighboring `~/.config/git/local.config`. On first creation, bootstrap preserves the account's Git identity and signing settings and adds the commented signing example from `.config/git/local.config` in the checkout. Edit the installed file for account-specific overrides; later bootstraps leave it untouched.

All profiles initially use:

```text
Michal Bradáč <michal.bradac@icloud.com>
```

### Create a GPG key for signing commits

Signing is off by default. Run these commands as the account that will sign commits. First, check the Git identity and look for an existing signing key:

```sh
git var GIT_AUTHOR_IDENT
gpg --list-secret-keys --fingerprint
```

If you already have a key marked `S` (signing) with the right email, reuse it. Otherwise, replace the example name and email below with your Git identity. For GitHub, use an email verified on your account.

```sh
gpg --quick-generate-key 'Your Name <you@example.com>' ed25519 sign 1y
gpg --list-secret-keys --fingerprint 'you@example.com'
```

Choose a strong passphrase when prompted. The new key expires in one year. Copy the full fingerprint printed directly below `sec` for your key, removing any spaces.

In `~/.config/git/local.config`, uncomment the signing settings and replace `YOUR_FINGERPRINT` below with that fingerprint:

```gitconfig
[user]
    signingKey = YOUR_FINGERPRINT
[commit]
    gpgSign = true
```

Export the **public** key, replacing `YOUR_FINGERPRINT` with the same value. Add the entire output, including the `BEGIN` and `END` lines, to your Git host (on GitHub: **Settings → SSH and GPG keys → New GPG key**). Never upload the private key.

```sh
gpg --armor --export YOUR_FINGERPRINT
```

After your next commit, run `git verify-commit HEAD` in that repository. `Good signature` confirms the commit was signed and verified locally.

### Login checks

Interactive Bash, Zsh, and Fish **login shells** run the `post-login` mise task. After updating the checkout, run `mise dot apply` to update the shell startup blocks. If `~/.post_login` still points to the deleted script in the checkout, remove that obsolete symlink.

Reconnect over SSH to start a fresh login session, or run `mise -C "$HOME" run --skip-tools post-login` to check credentials now. Non-login shells and non-interactive SSH commands do not run the task automatically.

The `oddin` purpose checks AWS credentials and runs `aws sso login` only if the check fails. For any purpose, a configured `user.signingKey` triggers a test signature; GPG handles the passphrase prompt and its cache. Neither step unlocks a desktop keyring.

Clear the GPG agent cache manually with:

```sh
gpgconf --kill gpg-agent
```
