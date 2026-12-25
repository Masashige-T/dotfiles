#!/bin/bash
set -euo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "$0")" && pwd)}"
WT_USERS_DIR="${WT_USERS_DIR:-/mnt/c/Users}"

case "$(uname -s)" in
  Darwin) _OS=mac ;;
  Linux)  _OS=linux ;;
  *)
    echo "Unsupported OS: $(uname -s)" >&2
    exit 1
    ;;
esac

backup_path() {
  local dest="$1.bak"
  if [ -e "$dest" ]; then
    dest="$dest.$(date +%Y%m%d%H%M%S)"
  fi
  echo "$dest"
}

link_file() {
  local src="$1" target="$2" backup
  if [ ! -e "$src" ]; then
    echo "Missing source: $src" >&2
    return 1
  fi
  mkdir -p "$(dirname "$target")"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    backup="$(backup_path "$target")"
    mv "$target" "$backup"
    echo "Backed up existing $(basename "$target") -> $(basename "$backup")"
  fi
  ln -sf "$src" "$target"
  echo "Linked $(basename "$target")"
}

files=(.bash_profile .bashrc .gitconfig .gitignore_global)

for file in "${files[@]}"; do
  link_file "$DOTFILES_DIR/$file" "$HOME/$file"
done

if [[ "$_OS" == "mac" ]]; then
  link_file "$DOTFILES_DIR/ghostty/config" "$HOME/.config/ghostty/config"
fi

link_file "$DOTFILES_DIR/starship.toml" "$HOME/.config/starship.toml"

if [[ "$_OS" == "linux" ]]; then
  wt_src="$DOTFILES_DIR/windows-terminal/settings.json"
  wt_target=""
  for wt_state_dir in "$WT_USERS_DIR"/*/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState; do
    if [ -d "$wt_state_dir" ]; then
      wt_target="$wt_state_dir/settings.json"
      break
    fi
  done

  if [ -z "$wt_target" ]; then
    echo "Skipped Windows Terminal: settings directory not found"
  elif [ -f "$wt_target" ] && cmp -s "$wt_src" "$wt_target"; then
    echo "Windows Terminal settings.json is already up to date"
  else
    if [ -e "$wt_target" ]; then
      wt_backup="$(backup_path "$wt_target")"
      cp "$wt_target" "$wt_backup"
      echo "Backed up existing settings.json -> $(basename "$wt_backup")"
    fi
    # WSL symlinks are not visible from Windows — copy instead
    cp "$wt_src" "$wt_target"
    echo "Copied Windows Terminal settings.json"
  fi
fi

# bash-completion が補完を探す場所: Homebrew 版は bash_completion.d、
# apt 版は $XDG_DATA_HOME/bash-completion/completions（コマンド名のファイルを遅延ロード）
if command -v brew &>/dev/null; then
  completion_dir="$(brew --prefix)/etc/bash_completion.d"
else
  completion_dir="${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions"
fi
mkdir -p "$completion_dir"
if command -v npm &>/dev/null; then
  npm completion > "$completion_dir/npm"
fi
if command -v pnpm &>/dev/null; then
  pnpm completion bash > "$completion_dir/pnpm"
fi
echo "Generated shell completions in $completion_dir"

if [ -f "$HOME/.profile" ] && [ ! -L "$HOME/.profile" ]; then
  profile_backup="$(backup_path "$HOME/.profile")"
  mv "$HOME/.profile" "$profile_backup"
  echo "Backed up obsolete .profile -> $(basename "$profile_backup")"
fi

if [[ "$_OS" == "linux" ]]; then
  echo ""
  echo "Run ./install-packages-linux.sh to install CLI tools (apt + installers)"
fi

echo "Done!"
