#!/usr/bin/env bats

WT_PACKAGE_DIR="AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState"

setup() {
  TEST_HOME="$(mktemp -d)"
  export HOME="$TEST_HOME"
  DOTFILES_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export DOTFILES_DIR

  STUB_DIR="$(mktemp -d)"
  FAKE_HOMEBREW="$(mktemp -d)"
  export FAKE_HOMEBREW
  export PATH="$STUB_DIR:$DOTFILES_DIR/test/stubs:$PATH"

  export WT_USERS_DIR="$TEST_HOME/no-windows/Users"
}

teardown() {
  rm -rf "$TEST_HOME" "$STUB_DIR" "$FAKE_HOMEBREW"
}

stub_os() {
  printf '#!/bin/bash\necho "%s"\n' "$1" > "$STUB_DIR/uname"
  chmod +x "$STUB_DIR/uname"
}

create_windows_terminal_dir() {
  WT_USERS_DIR="$TEST_HOME/windows/Users"
  WT_STATE_DIR="$WT_USERS_DIR/testuser/$WT_PACKAGE_DIR"
  mkdir -p "$WT_STATE_DIR"
}

assert_success() {
  if [ "$status" -ne 0 ]; then
    echo "setup.sh failed with status $status" >&2
    echo "$output" >&2
    return 1
  fi
}

assert_linked() {
  local target="$1" src="$2"
  [ -L "$target" ]
  [ "$(readlink "$target")" = "$src" ]
  [ -e "$target" ]
}

@test "dotfiles がホームディレクトリにリンクされること" {
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  assert_linked "$HOME/.bash_profile" "$DOTFILES_DIR/.bash_profile"
  assert_linked "$HOME/.bashrc" "$DOTFILES_DIR/.bashrc"
  assert_linked "$HOME/.gitconfig" "$DOTFILES_DIR/.gitconfig"
  assert_linked "$HOME/.gitignore_global" "$DOTFILES_DIR/.gitignore_global"
}

@test "starship.toml がリンクされること" {
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  assert_linked "$HOME/.config/starship.toml" "$DOTFILES_DIR/starship.toml"
}

@test "macOS の場合、ghostty/config がリンクされること" {
  stub_os Darwin

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  assert_linked "$HOME/.config/ghostty/config" "$DOTFILES_DIR/ghostty/config"
}

@test "Linux の場合、ghostty/config がリンクされないこと" {
  stub_os Linux

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ ! -e "$HOME/.config/ghostty/config" ]
}

@test "macOS でも Linux でもない場合、失敗すること" {
  stub_os FreeBSD

  run bash "$DOTFILES_DIR/setup.sh"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Unsupported OS: FreeBSD"* ]]
}

@test "既存ファイルがある場合、.bak にバックアップされること" {
  echo "old content" > "$HOME/.bash_profile"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$HOME/.bash_profile.bak")" = "old content" ]
  [ -L "$HOME/.bash_profile" ]
}

@test ".bak が既にある場合、既存のバックアップを上書きしないこと" {
  echo "first backup" > "$HOME/.bash_profile.bak"
  echo "old content" > "$HOME/.bash_profile"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$HOME/.bash_profile.bak")" = "first backup" ]
  [ "$(cat "$HOME"/.bash_profile.bak.*)" = "old content" ]
}

@test "二重実行した場合、バックアップが増えないこと" {
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ -L "$HOME/.bash_profile" ]
  [ -z "$(find "$HOME" -name '*.bak*')" ]
}

@test "既存の .profile がある場合、.profile.bak に退避されること" {
  echo "old profile" > "$HOME/.profile"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ ! -e "$HOME/.profile" ]
  [ "$(cat "$HOME/.profile.bak")" = "old profile" ]
}

@test "リンク元のファイルが無い場合、失敗すること" {
  empty_dotfiles="$(mktemp -d)"

  run env DOTFILES_DIR="$empty_dotfiles" bash "$DOTFILES_DIR/setup.sh"
  rm -rf "$empty_dotfiles"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Missing source"* ]]
  [ ! -L "$HOME/.bash_profile" ]
}

@test "途中のコマンドが失敗した場合、失敗すること" {
  echo "not a directory" > "$HOME/.config"

  run bash "$DOTFILES_DIR/setup.sh"

  [ "$status" -ne 0 ]
  [[ "$output" != *"Done!"* ]]
}

@test "brew がある場合、npm と pnpm の補完が bash_completion.d に生成されること" {
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$FAKE_HOMEBREW/etc/bash_completion.d/npm")" = "# stub npm completion" ]
  [ "$(cat "$FAKE_HOMEBREW/etc/bash_completion.d/pnpm")" = "# stub pnpm completion" ]
}

@test "brew が無い場合、補完がユーザーの bash-completion ディレクトリに生成されること" {
  cp "$DOTFILES_DIR/test/stubs/npm" "$DOTFILES_DIR/test/stubs/pnpm" "$STUB_DIR/"

  run env PATH="$STUB_DIR:/usr/bin:/bin" bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$HOME/.local/share/bash-completion/completions/npm")" = "# stub npm completion" ]
  [ "$(cat "$HOME/.local/share/bash-completion/completions/pnpm")" = "# stub pnpm completion" ]
}

@test "WSL2 の場合、Windows Terminal の settings.json がシンボリックリンクではなくコピーされること" {
  stub_os Linux
  create_windows_terminal_dir

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ -f "$WT_STATE_DIR/settings.json" ]
  [ ! -L "$WT_STATE_DIR/settings.json" ]
  cmp "$DOTFILES_DIR/windows-terminal/settings.json" "$WT_STATE_DIR/settings.json"
}

@test "WSL2 で既存の settings.json がある場合、.bak にバックアップされること" {
  stub_os Linux
  create_windows_terminal_dir
  echo '{"original": true}' > "$WT_STATE_DIR/settings.json"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$WT_STATE_DIR/settings.json.bak")" = '{"original": true}' ]
}

@test "WSL2 で二重実行した場合、元の settings.json が .bak に残ること" {
  stub_os Linux
  create_windows_terminal_dir
  echo '{"original": true}' > "$WT_STATE_DIR/settings.json"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$WT_STATE_DIR/settings.json.bak")" = '{"original": true}' ]
  [ "$(find "$WT_STATE_DIR" -name 'settings.json.bak*' | wc -l)" -eq 1 ]
}

@test "WSL2 でコピー後に settings.json が編集された場合、再実行で別名にバックアップされること" {
  stub_os Linux
  create_windows_terminal_dir
  echo '{"original": true}' > "$WT_STATE_DIR/settings.json"
  run bash "$DOTFILES_DIR/setup.sh"
  assert_success
  echo '{"edited": true}' > "$WT_STATE_DIR/settings.json"

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [ "$(cat "$WT_STATE_DIR/settings.json.bak")" = '{"original": true}' ]
  [ "$(cat "$WT_STATE_DIR"/settings.json.bak.*)" = '{"edited": true}' ]
  cmp "$DOTFILES_DIR/windows-terminal/settings.json" "$WT_STATE_DIR/settings.json"
}

@test "WSL2 で Windows Terminal のディレクトリが無い場合、スキップされること" {
  stub_os Linux

  run bash "$DOTFILES_DIR/setup.sh"
  assert_success

  [[ "$output" == *"Skipped Windows Terminal"* ]]
}
