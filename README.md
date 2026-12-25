# dotfiles

## 対応環境

- **macOS (Apple Silicon)** — Ghostty + Homebrew
- **Windows (WSL2 / Ubuntu)** — Windows Terminal + apt / 公式インストーラ

`setup.sh` と `.bash_profile` が OS を自動判定し、環境に応じた設定を適用する。

## Setup

### macOS

```bash
git clone git@github.com:Masashige-T/dotfiles.git ~/Desktop/dotfiles
cd ~/Desktop/dotfiles
./setup.sh
brew bundle --file=~/Desktop/dotfiles/Brewfile
./setup.sh   # npm / pnpm の補完を生成するため、ツール導入後にもう一度
```

Brewfile に入れていないもの（手動でインストールする）:

| 対象 | 入手先 |
|---|---|
| [Ghostty](https://ghostty.org/) | 公式サイト |
| [Visual Studio Code](https://code.visualstudio.com/) | 公式サイト（Brewfile の `vscode` 行は拡張機能のみ） |
| [OrbStack](https://orbstack.dev/) | 公式サイト |
| Source Han Code JP | Ghostty の日本語フォント。[adobe-fonts/source-han-code-jp](https://github.com/adobe-fonts/source-han-code-jp)（Homebrew なら `font-source-han-code-jp`） |

### WSL2 (Ubuntu)

```bash
git clone git@github.com:Masashige-T/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh
./install-packages-linux.sh
./setup.sh   # npm / pnpm の補完を生成するため、ツール導入後にもう一度
```

`install-packages-linux.sh` は Brewfile 相当の CLI ツールを apt と公式インストーラで入れる（x86_64 / arm64）。
JetBrainsMono Nerd Font は Windows 側のユーザーフォントへインストールする。

Brewfile との違い:

- PostgreSQL / Redis は入れない（WSL2 では Docker で動かす）
- yarn は入れない（必要なら Node 導入後に `npm install -g yarn`）
- GUI アプリと VS Code 拡張は対象外

Homebrew を使いたい場合は [Homebrew on Linux](https://docs.brew.sh/Homebrew-on-Linux) でも動く（`.bash_profile` が `/home/linuxbrew/.linuxbrew` を検出する）。

### setup.sh が行うこと

何度実行してもよい。既存のファイルは `.bak` に退避し、`.bak` が既にある場合は `.bak.<日時>` に退避する（バックアップは上書きしない）。

| 対象 | 配置先 | 備考 |
|---|---|---|
| `.bash_profile`, `.bashrc`, `.gitconfig`, `.gitignore_global` | `~/` | シンボリックリンク |
| `starship.toml` | `~/.config/starship.toml` | シンボリックリンク |
| `ghostty/config` | `~/.config/ghostty/config` | シンボリックリンク。macOS のみ |
| `windows-terminal/settings.json` | `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json` | コピー。WSL2 のみ。内容が同じなら何もしない |
| npm / pnpm の補完 | Homebrew の `etc/bash_completion.d`、無ければ `~/.local/share/bash-completion/completions` | コマンドがある場合のみ生成 |
| `~/.profile` | `~/.profile.bak` | `.bash_profile` があると bash は読まないので退避する |

Windows Terminal の設定はコピーなので、リポジトリ側を変更したら `./setup.sh` を再実行する。Windows Terminal の画面から設定を変えた場合、次回の `./setup.sh` でその内容はバックアップに退避される。

`windows-terminal/settings.json.default` は Windows Terminal 1.23 が生成した初期設定で、`settings.json` を作り直すときの比較用（配置はされない）。

### シェルの構成

| ファイル | 読まれるタイミング | 役割 |
|---|---|---|
| `.bash_profile` | ログインシェル | PATH と環境変数（Homebrew, pnpm, Cargo, Bun, OrbStack など）。最後に `.bashrc` を読む |
| `.bashrc` | ログインシェル（`.bash_profile` 経由）と、非ログインの対話シェル | rbenv / fnm の初期化。対話シェルのときだけ補完と Starship |

### ターミナル

| 環境 | ターミナル | 設定ファイル |
|---|---|---|
| macOS | [Ghostty](https://ghostty.org/) | `ghostty/config` |
| WSL2 | [Windows Terminal](https://github.com/microsoft/terminal) | `windows-terminal/settings.json` |

どちらも Tokyo Night テーマ、JetBrainsMono Nerd Font、透過度 90% で統一。

### Starship

[Starship](https://starship.rs/) プロンプト（Tokyo Night テーマ）。`setup.sh` で `~/.config/starship.toml` にリンクされる。

### ランタイム (Brewfile / install-packages-linux.sh で入らないもの)

```bash
# Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# Node (fnm は Brewfile / install-packages-linux.sh で入る。プロジェクトのバージョンは cd 時に自動切替)
fnm install 22
fnm default 22

# pnpm (macOS のみ手動。WSL2 は install-packages-linux.sh が入れる)
# 公式 standalone。シェル設定は .bash_profile で管理するので書き換えさせない
curl -fsSL https://get.pnpm.io/install.sh | env PNPM_NO_MODIFY_PATH=1 sh -

# Ruby (rbenv)
rbenv install 3.4.3
rbenv global 3.4.3

# Bun
curl -fsSL https://bun.sh/install | bash
```

## メンテナンス

### Lint / Test

```bash
./lint.sh
```

ShellCheck（全スクリプトと bats ファイル）、taplo（`starship.toml`）、bats（`test/`）をまとめて実行する。CI（Ubuntu / macOS）も同じ `./lint.sh` を実行する。

| テスト | 内容 |
|---|---|
| `test/setup.bats` | `setup.sh` のリンク・バックアップ・OS 分岐・補完生成。`uname` / `brew` / `npm` / `pnpm` はスタブなので、どの OS でも全ケースが走る |
| `test/shell.bats` | 空の `$HOME` と空の環境変数でシェルを実際に起動し、エラーが出ないこと・各ツールが有効になることを確認する。入っていないツールのケースは skip される |

### Brewfile を現状に更新したい時

```bash
brew bundle dump --file=~/Desktop/dotfiles/Brewfile --force
```

`--force` で既存の Brewfile を上書きする。必要に応じて中身を精査してから commit。
