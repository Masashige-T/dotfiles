# shellcheck shell=bash

# シェル関数と alias は子プロセスに継承されないため、それらを定義する初期化は
# .bash_profile（ログインシェルのみ）ではなく、非ログインシェルも読むこのファイルに置く
if command -v rbenv &>/dev/null; then
  eval "$(rbenv init - bash)"
fi

if command -v fnm &>/dev/null; then
  eval "$(fnm env --use-on-cd --version-file-strategy=recursive --resolve-engines --shell bash)"
fi

[[ $- == *i* ]] || return 0

if [[ -r "${HOMEBREW_PREFIX:-}/etc/profile.d/bash_completion.sh" ]]; then
  # shellcheck source=/dev/null
  . "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh"
elif [[ -f /usr/share/bash-completion/bash_completion ]]; then
  # shellcheck source=/dev/null
  . /usr/share/bash-completion/bash_completion
fi

if command -v starship &>/dev/null; then
  eval "$(starship init bash)"
fi
