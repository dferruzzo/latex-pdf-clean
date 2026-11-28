#!/bin/sh
# Generic entrypoint: run whatever TeX command was requested.
#   docker run IMAGE latexmk -pdf main.tex
#   docker run IMAGE lualatex main.tex
# Without arguments, prints the TeX Live version.
set -e

# When running as an arbitrary --user UID, HOME may not exist or be writable.
# LuaTeX (luaotfload) and others need a writable cache directory.
if [ -z "$HOME" ] || [ ! -w "$HOME" ]; then
  export HOME=/tmp
fi
export TEXMFVAR="${TEXMFVAR:-$HOME/.texlive/texmf-var}"

if [ "$#" -eq 0 ]; then
  exec tex --version
fi

exec "$@"
