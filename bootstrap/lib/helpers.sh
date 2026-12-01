#!/usr/bin/env bash
# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles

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
PROJECT_NAME="Aviel's Dots"

# Is this command installed?  Usage:  if has_command bat; then ...
has_command() {
  local name="$1"

  if command -v "$name" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

# Print a character several times.  Example:  repeat_char "-" 5  ->  -----
repeat_char() {
  local char="$1"
  local count="$2"
  local result=""
  local i

  for ((i = 0; i < count; i++)); do
    result="$result$char"
  done
  printf '%s' "$result"
}

# Print text centered inside a line of the given width.
print_centered() {
  local color="$1"
  local text="$2"
  local width="$3"
  local spaces=$(((width - ${#text}) / 2))

  printf "%s${color}%s${COLOR_RESET}\n" "$(repeat_char " " "$spaces")" "$text"
}

# Turn a script path into a banner title.
#   script_title "/home/me/dotfiles/common/scripts/dots-update/dots-update"   ->   "Dots Update"
script_title() {
  local name
  local word
  local first_letter
  local title=""

  # /path/to/dots-update.sh  ->  dots-update
  name="$(basename "$1")"
  name="${name%.*}"

  # dots-update  ->  dots update
  name="${name//-/ }"

  # dots update  ->  Dots Update  (tr also works on macOS's old Bash)
  for word in $name; do
    first_letter="$(printf '%s' "${word:0:1}" | tr '[:lower:]' '[:upper:]')"
    title="$title $first_letter${word:1}"
  done

  # Remove the space in front
  echo "${title# }"
}

# Big banner: the title in big letters, a subtitle and "by ...".
#   show_banner                                             title from the script name, subtitle "Aviel's Dots"
#   show_banner "Aviel's Dots" "Linux dotfiles bootstrap"   to use own title and subtitle
#
# The title is piped into figlet. On a clean computer figlet is not
# installed yet (the installer adds it), so then:
#   - "Aviel's Dots" uses the built-in logo below
#   - any other title is shown as plain text
show_banner() {
  # No title given? Use the name of the running script ($0).
  local title="${1:-$(script_title "$0")}"
  # No subtitle given? Use the project name.
  local subtitle="${2:-$PROJECT_NAME}"
  local by="by $AUTHOR_NAME"
  local art

  clear
  echo

  # Turn the title into big letters
  if has_command figlet; then
    art="$(echo "$title" | figlet)"
  elif [ "$title" = "$PROJECT_NAME" ]; then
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
  local width=50
  local line
  while IFS= read -r line; do
    if [ "${#line}" -gt "$width" ]; then
      width="${#line}"
    fi
  done <<<"$art"

  printf "${COLOR_PEACH}%s${COLOR_RESET}\n" "$art"
  echo
  print_centered "$COLOR_BLUE" "$subtitle" "$width"
  print_centered "$COLOR_TEXT" "$by" "$width"
  echo
  printf "${COLOR_PEACH}%s${COLOR_RESET}\n" "$(repeat_char "-" "$width")"
  echo
}

show_loading() {
  local message="$1"

  printf "${COLOR_PEACH}::${COLOR_RESET} %s\n" "$message"
}

# Rebuild bat's theme cache so it finds the Catppuccin themes.
# Debian and Ubuntu call the command "batcat" instead of "bat".
build_bat_cache() {
  local bat_command="bat"
  if has_command batcat; then
    bat_command="batcat"
  fi

  show_loading "Building bat theme cache..."
  "$bat_command" cache --build
}

# Run a command in the background with an animated spinner.
#   run_with_spinner "Cloning dotfiles" git clone ...
#
# Only use for non-interactive steps: output is hidden, so it must
# never wrap something that prompts (e.g. sudo).
# If the command fails, its output is shown so you can see why.
run_with_spinner() {
  local message="$1"
  shift

  # Save the command's output in a temporary file
  local output_file
  output_file="$(mktemp)"

  # Start the command in the background and remember its process id
  "$@" >"$output_file" 2>&1 &
  local pid=$!

  local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  local frame_number=0

  # Redraw the same line every 0.1 seconds while the command runs
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r${COLOR_PEACH}%s${COLOR_RESET} %s" "${frames[$frame_number]}" "$message"

    frame_number=$((frame_number + 1))
    if [ "$frame_number" -ge "${#frames[@]}" ]; then
      frame_number=0
    fi

    sleep 0.1
  done

  # Get the command's exit status (0 means success)
  local status
  if wait "$pid"; then
    status=0
  else
    status=$?
  fi

  if [ "$status" -eq 0 ]; then
    printf "\r${COLOR_GREEN}✓${COLOR_RESET} %s\n" "$message"
  else
    printf "\r${COLOR_PEACH}✗${COLOR_RESET} %s\n" "$message"
    cat "$output_file" >&2
  fi

  rm -f "$output_file"
  return "$status"
}

show_done() {
  local message="$1"

  echo
  printf "${COLOR_PEACH}%s${COLOR_RESET}\n" "$(repeat_char "-" 50)"
  echo
  printf "${COLOR_GREEN}[DONE]${COLOR_RESET} %s\n" "$message"
  echo
}
