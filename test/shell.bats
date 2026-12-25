#!/usr/bin/env bats

# tty の無い環境で bash -i を起動すると、設定ファイルの内容に関係なく bash 自身が出す警告
JOB_CONTROL_WARNINGS='cannot set terminal process group|no job control in this shell'

setup() {
  TEST_HOME="$(mktemp -d)"
  DOTFILES_DIR="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  ln -s "$DOTFILES_DIR/.bash_profile" "$TEST_HOME/.bash_profile"
  ln -s "$DOTFILES_DIR/.bashrc" "$TEST_HOME/.bashrc"
  BASH_BIN="$(command -v bash)"
}

teardown() {
  rm -rf "$TEST_HOME"
}

login_shell() {
  env -i HOME="$TEST_HOME" TERM=xterm-256color LC_ALL=C \
    "$BASH_BIN" --login "$@" 2>"$TEST_HOME/stderr"
}

non_login_interactive_shell() {
  env -i HOME="$TEST_HOME" TERM=xterm-256color LC_ALL=C PATH="$PATH" \
    "$BASH_BIN" -i "$@" 2>"$TEST_HOME/stderr"
}

assert_no_startup_errors() {
  local errors
  errors="$(grep -v -E "$JOB_CONTROL_WARNINGS" "$TEST_HOME/stderr" || true)"
  if [ -n "$errors" ]; then
    echo "$errors" >&2
    return 1
  fi
}

require_in_login_shell() {
  login_shell -c "command -v $1" >/dev/null || skip "$1 がログインシェルの PATH に無い"
}

require_in_non_login_shell() {
  non_login_interactive_shell -c "command -v $1" >/dev/null || skip "$1 が PATH に無い"
}

@test "ログインシェルがエラー出力なしで起動すること" {
  login_shell -i -c ':'

  assert_no_startup_errors
}

@test "非対話のログインシェルがエラー出力なしで起動すること" {
  login_shell -c ':'

  assert_no_startup_errors
}

@test "非ログインの対話シェルがエラー出力なしで起動すること" {
  non_login_interactive_shell -c ':'

  assert_no_startup_errors
}

@test "Homebrew がある場合、ログインシェルで brew に PATH が通ること" {
  [[ -x /opt/homebrew/bin/brew || -x /home/linuxbrew/.linuxbrew/bin/brew ]] || skip "Homebrew が無い"

  login_shell -c 'command -v brew'
}

@test "starship がある場合、ログインシェルのプロンプトが Starship になること" {
  require_in_login_shell starship

  login_shell -i -c 'declare -F starship_precmd'
}

@test "starship がある場合、非ログインの対話シェルのプロンプトも Starship になること" {
  require_in_non_login_shell starship

  non_login_interactive_shell -c 'declare -F starship_precmd'
}

@test "starship がある場合、非対話のシェルでは Starship を読み込まないこと" {
  require_in_login_shell starship

  run login_shell -c 'declare -F starship_precmd'

  [ "$status" -ne 0 ]
}

@test "fnm がある場合、ログインシェルで cd が fnm のフックになること" {
  require_in_login_shell fnm

  login_shell -i -c 'alias cd'
}

@test "fnm がある場合、非ログインの対話シェルでも cd が fnm のフックになること" {
  require_in_non_login_shell fnm

  non_login_interactive_shell -c 'alias cd'
}

@test "fnm がある場合、非対話のログインシェルでも fnm の node に PATH が通ること" {
  require_in_login_shell fnm

  # shellcheck disable=SC2016
  login_shell -c '[[ ":$PATH:" == *":$FNM_MULTISHELL_PATH/bin:"* ]]'
}

@test "rbenv がある場合、ログインシェルで rbenv がシェル関数になること" {
  require_in_login_shell rbenv

  login_shell -i -c 'declare -F rbenv'
}

@test "rbenv がある場合、非ログインの対話シェルでも rbenv がシェル関数になること" {
  require_in_non_login_shell rbenv

  non_login_interactive_shell -c 'declare -F rbenv'
}
