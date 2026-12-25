# shellcheck shell=bash

case "$(uname -s)" in
  Darwin) _OS=mac ;;
  Linux)  _OS=linux ;;
esac

if [[ "$_OS" == "mac" ]]; then
  export BASH_SILENCE_DEPRECATION_WARNING=1
fi

if [[ "$_OS" == "mac" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

export PATH="$HOME/.local/bin:$PATH"

if [[ -d "$HOME/.rbenv/bin" ]]; then
  export PATH="$HOME/.rbenv/bin:$PATH"
fi

if [[ -d "$HOME/.tfenv" ]]; then
  export PATH="$HOME/.tfenv/bin:$PATH"
fi

if [[ "$_OS" == "mac" ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="$HOME/.local/share/pnpm"
fi
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac

if [[ -f "$HOME/.cargo/env" ]]; then
  # shellcheck source=/dev/null
  . "$HOME/.cargo/env"
fi

export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

if [[ "$_OS" == "mac" ]]; then
  # shellcheck source=/dev/null
  source ~/.orbstack/shell/init.bash 2>/dev/null || :
fi

if [ -f ~/.bashrc ]; then
  # shellcheck source=/dev/null
  source ~/.bashrc
fi
