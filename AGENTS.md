# Instructions

This is a dotfiles project, for managing dotfiles across machines.

Prefer declarative configuration over scripts throughout this repository. Use the tool's documented settings when they express the desired behavior; reserve scripts and hooks for logic those settings cannot express.

This project uses [`mise bootstrap`](https://mise.jdx.dev/bootstrap.html) to manage machines. Consult the bootstrap guide before changing machine setup, or the [dotfiles guide](https://mise.jdx.dev/dotfiles.html) for file tracking and linking.

For other mise questions, start with [`llms.txt`](https://mise.jdx.dev/llms.txt), the official documentation index. If a tool or environment variable is missing in a non-interactive shell, see the [coding agents guide](https://mise.jdx.dev/agents.html). Use `mise x -- <command>` to run a single command in the project's mise environment.

## Writing mise configuration

For example, to copy a managed file, set `mode = "copy"` on its `dotfiles` entry rather than writing a hook that runs `cp`.

Keep scalar settings and single-option entries on one line. For entries with several fields or a multiline value, use a named TOML table so each field starts on its own line:

```toml
[dotfiles]
"~/.config/git/config" = { mode = "copy" }

[dotfiles."~/.zshrc/tools"]
block = '''
export GPG_TTY="$(tty)"
eval "$(starship init zsh)"
'''
```

## Testing changes

Run Linux tests in **named, reusable Docker containers**. Bind-mount the working tree read-only so edits are visible without rebuilding. Keep installed tools, managed files, and mise's saved profile in the container. Use a separate name per checkout and profile; never mount the host home, credentials, or Docker socket.

Example Debian fixture for the `admin` profile, run from the repository root:

```sh
name=dotfiles-test-debian-admin
# First use only:
docker create --name "$name" --mount "type=bind,src=$PWD,dst=/root/.dotfiles,readonly" \
  -w /root/.dotfiles debian:bookworm-slim sleep infinity

# Each test session:
docker start "$name"
# On first use, install Git, mise (version in README.md), and the shells under test inside the container.
docker exec "$name" mise -E admin trust --all
docker exec "$name" mise -E admin config ls
# Run the affected checks below with docker exec; add -it for interactive login tests.
docker stop "$name"
```

Restart the same container for the next change; do not use `--rm`. For a first-bootstrap regression, create a separately named clean fixture rather than resetting the reusable one. For `agent`, mount the checkout at the test user's `~/.dotfiles` and run checks as that user, not root.

- **Bootstrap and profiles:** Place the working tree at `~/.dotfiles` in the test environment. Use the affected role and purpose from `README.md` and check `mise config ls` to confirm the intended files are loaded. Preview with `mise bootstrap --dry-run`, then apply the affected part (for example, `mise bootstrap --only dotfiles`). Inspect the resulting link, copy, or managed block. Apply again and check that blocks are not duplicated and account-local settings survive.
- **Login hooks:** After applying the startup files, launch each affected shell in a terminal (`bash -il`, `zsh -il`, or `fish -il`). Use test credentials or stand-ins for `aws` and `gpg`, never personal credentials. Verify the expected prompt or command runs once at interactive login and not in an interactive non-login shell or a non-interactive login shell. Running `post-login` directly does not test shell startup.
- **Pi extensions:** Run the affected extension's adjacent test (`.pi/agent/extensions/prompt-ui/test.ts` or `.pi/agent/extensions/tuicr/index.test.ts`) with its runtime dependencies available.

Report the container, profile, command, and observed result. A dry run is not an apply test. A plain Linux container cannot verify macOS behavior or a real systemd login session; report those paths as untested unless exercised in a matching environment.
