#!/bin/zsh -l
# Mac: double-click this file to open the map editor.
cd "$(dirname "$0")"
[ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh" >/dev/null 2>&1
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v node >/dev/null; then echo "Install Node.js first: https://nodejs.org"; read -k1; exit 1; fi
exec node server.mjs
