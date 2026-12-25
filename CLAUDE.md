# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Dotfiles repo for a Bash + Starship setup on macOS (Apple Silicon, Ghostty, Homebrew) and WSL2 Ubuntu (Windows Terminal, apt). On macOS the repo lives at `~/Desktop/dotfiles`. `setup.sh` deploys config files with symlinks (Windows Terminal settings are copied).

## Key Commands

```bash
# Deploy config files (idempotent; existing files are moved to .bak, never overwriting an older backup)
./setup.sh

# macOS: install Homebrew packages
brew bundle --file=~/Desktop/dotfiles/Brewfile

# macOS: update Brewfile from currently installed packages
brew bundle dump --file=~/Desktop/dotfiles/Brewfile --force

# WSL2: install the CLI tools the Brewfile provides on macOS (apt + official installers)
./install-packages-linux.sh
```

## Architecture

- **`setup.sh`** — Links dotfiles into `$HOME` and `~/.config/`, copies Windows Terminal settings on WSL2, and generates npm / pnpm completions (Homebrew's `bash_completion.d`, or `~/.local/share/bash-completion/completions` without Homebrew). Runs under `set -euo pipefail`. `DOTFILES_DIR` and `WT_USERS_DIR` (default `/mnt/c/Users`) can be overridden; tests rely on this.
- **`.bash_profile`** — Login shell: exported environment only (Homebrew, PATH for `~/.local/bin`, rbenv, tfenv, pnpm, Cargo, Bun, OrbStack). Sources `.bashrc` last.
- **`.bashrc`** — Read by login shells (via `.bash_profile`) and by non-login interactive shells. Initializes rbenv and fnm here because shell functions and aliases are not inherited by child shells. Loads bash-completion and Starship only when interactive. Every tool is guarded by `command -v`, so a machine without it starts without errors.
- **`install-packages-linux.sh`** — WSL2 counterpart of the Brewfile (x86_64 / arm64): apt packages, gh, AWS CLI, Starship, uv, fnm, pnpm, rbenv, tfenv, bats, taplo, and JetBrainsMono Nerd Font into the Windows user fonts.
- **`starship.toml`** — Starship prompt config with Tokyo Night theme and Nerd Font icons. Shows directory, git, and language versions (Node, Bun, Ruby, Rust, Python, Go, PHP).
- **`ghostty/config`** — Ghostty terminal: JetBrainsMono Nerd Font, Tokyo Night palette, semi-transparent background. Shell is `/opt/homebrew/bin/bash --login`.
- **`windows-terminal/settings.json`** — Windows Terminal settings (same theme and font as Ghostty). `settings.json.default` is the file Windows Terminal 1.23 generates, kept only for comparison; it is not deployed.
- **`Brewfile`** — Homebrew taps, formulae, casks, and VS Code extensions. Ghostty, VS Code, OrbStack, and the Source Han Code JP font are installed manually and are not in it.
- **`.gitconfig`** / **`.gitignore_global`** — Git identity and global ignores.

## Deploy Targets

| Source | Destination | Method |
|---|---|---|
| `.bash_profile`, `.bashrc`, `.gitconfig`, `.gitignore_global` | `~/` | symlink |
| `starship.toml` | `~/.config/starship.toml` | symlink |
| `ghostty/config` | `~/.config/ghostty/config` | symlink (macOS only) |
| `windows-terminal/settings.json` | `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json` | copy (WSL2 only; WSL symlinks are not visible from Windows) |

## Lint & Test

```bash
# Run all checks (ShellCheck + taplo + bats)
./lint.sh

# Individual tools
shellcheck setup.sh install-packages-linux.sh lint.sh .bash_profile .bashrc test/*.bats test/stubs/*
taplo check starship.toml
bats test/
```

- **`test/setup.bats`** — `setup.sh` behavior. `uname`, `brew`, `npm`, and `pnpm` are stubbed, so the macOS and Linux branches both run on any OS, and nothing outside the temp `$HOME` is touched.
- **`test/shell.bats`** — Starts real shells with an empty environment and a temp `$HOME` (login, non-interactive login, non-login interactive) and checks that startup prints no errors and that brew / Starship / fnm / rbenv take effect. Cases for a tool that is not installed are skipped.

CI runs `./lint.sh` on `ubuntu-latest` and `macos-latest` on push/PR to `main` via `.github/workflows/ci.yml`.

## Workflow

- タスク完了時は `./lint.sh` を実行して全チェックがパスすることを確認してから commit → push する。
- ユーザーとの会話は日本語で行う。

## Notes

- README and commit messages are in Japanese.
- Runtime version managers (rbenv, fnm) are initialized in `.bashrc`. On macOS fnm and yarn come from the Brewfile; on WSL2 fnm comes from `install-packages-linux.sh` and yarn is not installed. pnpm comes from its standalone installer on both (`PNPM_NO_MODIFY_PATH=1` so it never edits shell config). Corepack is intentionally not used (dropped from Node 25+).
- PostgreSQL and Redis are in the Brewfile only; on WSL2 they run in Docker.
