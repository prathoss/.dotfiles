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
