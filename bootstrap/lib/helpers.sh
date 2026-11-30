#!/usr/bin/env bash
# ------------------------------------
# Shared bootstrap helpers
# Colors, banner and status output.
# Change branding/theme here once.
# ------------------------------------

# Catppuccin Macchiato palette
COLOR_PEACH='\033[38;2;245;169;127m'
COLOR_BLUE='\033[38;2;138;173;244m'
COLOR_GREEN='\033[38;2;166;218;149m'
COLOR_TEXT='\033[38;2;202;211;245m'
COLOR_RESET='\033[0m'

AUTHOR_NAME="Aviel Skrypnyk"

# Big banner: the title in big letters, a subtitle and "by ...".
#   show_banner "Aviel's Dots" "Linux dotfiles bootstrap"
#
# The title is piped into figlet. On a clean computer figlet is not
# installed yet (the installer adds it), so then:
#   - "Aviel's Dots" uses the built-in logo below
#   - any other title is shown as plain text
show_banner() {
  local title="$1"
  local subtitle="$2"
  local by="by $AUTHOR_NAME"
  local art width divider

  clear
  echo

  # Turn the title into big letters
  if command -v figlet >/dev/null 2>&1; then
    art="$(echo "$title" | figlet)"
  elif [ "$title" = "Aviel's Dots" ]; then
    # Built-in logo, inline so it always shows (even when helpers are fetched
    # over the network). Avoids a heredoc, which doesn't survive eval.
    art="$(printf '%s\n' \
      '    _        _      _ _       ____        _       ' \
      '   / \__   _(_) ___| ( )___  |  _ \  ___ | |_ ___ ' \
      '  / _ \ \ / / |/ _ \ |// __| | | | |/ _ \| __/ __|' \
      ' / ___ \ V /| |  __/ | \__ \ | |_| | (_) | |_\__ \' \
      '/_/   \_\_/ |_|\___|_| |___/ |____/ \___/ \__|___/')"
  else
    art="$title"
  fi

  # Find the widest line, so the subtitle and divider line up under the title.
  # Never go below 50 so short titles still get a full-width banner.
  width="$(echo "$art" | awk '{ if (length > max) max = length } END { print max }')"
  if [ "$width" -lt 50 ]; then
    width=50
  fi

  # A line of dashes as wide as the title
  divider="$(printf '%*s' "$width" '' | tr ' ' '-')"

  printf "${COLOR_PEACH}%s${COLOR_RESET}\n" "$art"
  echo
  # Center the two lines under the title
  printf "${COLOR_BLUE}%*s%s${COLOR_RESET}\n" "$(((width - ${#subtitle}) / 2))" "" "$subtitle"
  printf "${COLOR_TEXT}%*s%s${COLOR_RESET}\n" "$(((width - ${#by}) / 2))" "" "$by"
  echo
  printf "${COLOR_PEACH}%s${COLOR_RESET}\n" "$divider"
  echo
}

show_loading() {
  printf "${COLOR_PEACH}::${COLOR_RESET} %s\n" "$1"
}

# Run a command in the background with an animated spinner.
# Only use for non-interactive steps: output is hidden, so it must
# never wrap something that prompts (e.g. sudo).
run_with_spinner() {
  local message="$1"
  shift

  "$@" >/dev/null 2>&1 &
  local pid=$!

  local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  local n=${#frames[@]}
  local i=0

  # Redraw the same line each tick while the command runs
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r${COLOR_PEACH}%s${COLOR_RESET} %s" "${frames[i]}" "$message"
    i=$(((i + 1) % n))
    sleep 0.1
  done

  if wait "$pid"; then
    printf "\r${COLOR_GREEN}✓${COLOR_RESET} %s\n" "$message"
  else
    printf "\r${COLOR_PEACH}✗${COLOR_RESET} %s\n" "$message"
  fi
}

show_done() {
  echo
  printf "${COLOR_PEACH}--------------------------------------------------${COLOR_RESET}\n"
  echo
  printf "${COLOR_GREEN}[DONE]${COLOR_RESET} %s\n" "$1"
  echo
}
