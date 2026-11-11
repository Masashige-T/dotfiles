# shellcheck shell=bash

# -- OS detection --
case "$(uname -s)" in
  Darwin) _OS=mac ;;
  Linux)  _OS=linux ;;
esac

# -- macOS only --
if [[ "$_OS" == "mac" ]]; then
  # Suppress "default interactive shell is now zsh" warning
  export BASH_SILENCE_DEPRECATION_WARNING=1
fi

# -- Homebrew --
if [[ "$_OS" == "mac" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# -- PATH --
export PATH="$HOME/.local/bin:$PATH"

# -- Ruby (rbenv) --
if [[ -d "$HOME/.rbenv" ]]; then
  export PATH="$HOME/.rbenv/bin:$PATH"
  eval "$(rbenv init -)"
fi

# -- Terraform (tfenv) --
if [[ -d "$HOME/.tfenv" ]]; then
  export PATH="$HOME/.tfenv/bin:$PATH"
fi

# -- Node (fnm) --
# .node-version / .nvmrc / package.json の engines.node を見て cd 時に自動切替
if command -v fnm &>/dev/null; then
  eval "$(fnm env --use-on-cd --version-file-strategy=recursive --resolve-engines --shell bash)"
fi

# -- pnpm (standalone: curl -fsSL https://get.pnpm.io/install.sh) --
if [[ "$_OS" == "mac" ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="$HOME/.local/share/pnpm"
fi
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac

# -- Rust (Cargo) --
if [[ -f "$HOME/.cargo/env" ]]; then
  # shellcheck source=/dev/null
  . "$HOME/.cargo/env"
fi

# -- Bun --
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# -- OrbStack (macOS only) --
if [[ "$_OS" == "mac" ]]; then
  # shellcheck source=/dev/null
  source ~/.orbstack/shell/init.bash 2>/dev/null || :
fi

# -- Bash Completion --
if command -v brew &>/dev/null; then
  # shellcheck source=/dev/null
  [[ -r "$(brew --prefix)/etc/profile.d/bash_completion.sh" ]] && . "$(brew --prefix)/etc/profile.d/bash_completion.sh"
elif [[ -f /usr/share/bash-completion/bash_completion ]]; then
  # shellcheck source=/dev/null
  . /usr/share/bash-completion/bash_completion
fi

# -- Interactive shell settings --
if [ -f ~/.bashrc ]; then
  # shellcheck source=/dev/null
  source ~/.bashrc
fi
