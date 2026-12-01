#!/usr/bin/env bash
# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_PATH="$SCRIPT_DIR/bunq-suite/Bunq.Cli/Bunq.Cli.csproj"

# Shared banner helpers (the repo folder is three folders up)
# shellcheck source=../../../bootstrap/lib/helpers.sh
source "$SCRIPT_DIR/../../../bootstrap/lib/helpers.sh"

# No arguments opens the menu, so show the banner first.
# Commands like "bunq login" stay quiet, so they work in other scripts.
if [[ $# -eq 0 ]]; then
  show_banner
fi

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"

RID="linux-x64"
if [[ "$OS_NAME" == "Darwin" ]]; then
  if [[ "$ARCH_NAME" == "arm64" ]]; then
    RID="osx-arm64"
  else
    RID="osx-x64"
  fi
else
  if [[ "$ARCH_NAME" == "aarch64" ]]; then
    RID="linux-arm64"
  fi
fi

DIST_BIN="$SCRIPT_DIR/dist/$RID/bunq"

if [[ -x "$DIST_BIN" ]]; then
  exec "$DIST_BIN" "$@"
fi

exec dotnet run --project "$PROJECT_PATH" -- "$@"
