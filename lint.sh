#!/bin/bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DOTFILES_DIR"
failed=0

echo "=== ShellCheck ==="
if shellcheck setup.sh install-packages-linux.sh lint.sh .bash_profile .bashrc test/*.bats test/stubs/*; then
  echo "✔ ShellCheck passed"
else
  echo "✘ ShellCheck failed"
  failed=1
fi

echo ""
echo "=== taplo (TOML) ==="
if taplo check starship.toml; then
  echo "✔ taplo passed"
else
  echo "✘ taplo failed"
  failed=1
fi

echo ""
echo "=== bats (tests) ==="
if bats test/; then
  echo "✔ bats passed"
else
  echo "✘ bats failed"
  failed=1
fi

echo ""
if [ "$failed" -eq 0 ]; then
  echo "All checks passed!"
else
  echo "Some checks failed."
  exit 1
fi
