#!/usr/bin/env bash
# Made by Aviel Skrypnyk
# Updates your dotfiles from GitHub.
#
#   dots-update         update now
#   dots-update --ask   only ask when a new version exists (used at startup)

set -euo pipefail

# The repo folder is three folders above this script.
SCRIPT_FOLDER="$(dirname "${BASH_SOURCE[0]}")"
DOTFILES="$(cd "$SCRIPT_FOLDER/../../.." && pwd)"

REMOTE_VERSION_URL="https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/VERSION"
RELEASES_URL="https://github.com/AvielSkrypnyk/dotfiles/releases"

# shellcheck source=../../../bootstrap/lib/helpers.sh
. "$DOTFILES/bootstrap/lib/helpers.sh"

# These are filled in while the update runs.
BRANCH=""        # the branch you are on now
LATEST_COMMIT="" # the newest commit of main on GitHub
OS_PACKAGE=""    # the stow folder for this OS: "linux" or "macos"
CHANGE_ACTION="" # what to do with local changes: keep, stash, discard or cancel

# ------------------------------------
# Small helpers
# ------------------------------------

# Run git inside the dotfiles folder.
dots_git() {
  git -C "$DOTFILES" "$@"
}

# Are we running in a terminal where we can ask questions?
is_terminal() {
  if [ -t 0 ] && [ -t 1 ]; then
    return 0
  fi
  return 1
}

# Ask a yes/no question. Only "y" or "yes" counts as yes.
confirm() {
  local question="$1"
  local answer

  if ! read -rp "$question [y/N] " answer; then
    return 1
  fi

  case "$answer" in
    y | Y | yes | Yes | YES) return 0 ;;
    *) return 1 ;;
  esac
}

get_os_package() {
  local system
  system="$(uname -s)"

  if [ "$system" = "Darwin" ]; then
    echo "macos"
  elif [ "$system" = "Linux" ]; then
    echo "linux"
  else
    echo "Unsupported OS: $system" >&2
    return 1
  fi
}

get_local_version() {
  tr -d '[:space:]' <"$DOTFILES/VERSION"
}

# Prints the newest version on GitHub, or nothing when offline.
get_remote_version() {
  local version

  if ! version="$(curl -fsSL --max-time 3 "$REMOTE_VERSION_URL" 2>/dev/null)"; then
    return 0
  fi
  echo "$version" | tr -d '[:space:]'
}

# Print Markdown with colors when bat is installed, as plain text otherwise.
show_markdown() {
  local text="$1"

  if has_command batcat; then
    printf '%s\n' "$text" | batcat --paging=never --style=plain --language=md
  elif has_command bat; then
    printf '%s\n' "$text" | bat --paging=never --style=plain --language=md
  else
    printf '%s\n' "$text"
  fi
}

# ------------------------------------
# Checks
# ------------------------------------

# Stop early when the update can't run safely.
check_can_update() {
  if [ ! -e "$DOTFILES/.git" ]; then
    echo "ZIP copies cannot update. Use a Git clone and keep your existing files as a backup." >&2
    return 1
  fi

  if ! is_terminal; then
    echo "Run dots-update in a terminal to confirm the update." >&2
    return 1
  fi

  if ! has_command stow; then
    echo "Install GNU Stow first." >&2
    return 1
  fi

  BRANCH="$(dots_git branch --show-current)"
  if [ -z "$BRANCH" ]; then
    echo "Detached HEAD: switch to a branch first." >&2
    return 1
  fi
}

has_local_main() {
  if dots_git show-ref --verify --quiet refs/heads/main; then
    return 0
  fi
  return 1
}

# Does local main have commits that GitHub doesn't have?
local_main_is_ahead() {
  if ! has_local_main; then
    return 1
  fi

  if dots_git merge-base --is-ancestor main "$LATEST_COMMIT"; then
    return 1
  fi
  return 0
}

is_up_to_date() {
  local current_commit
  current_commit="$(dots_git rev-parse HEAD)"

  if [ "$BRANCH" = "main" ] && [ "$current_commit" = "$LATEST_COMMIT" ]; then
    return 0
  fi
  return 1
}

has_local_changes() {
  local changes
  changes="$(dots_git status --porcelain=v1 --untracked-files=all)"

  if [ -n "$changes" ]; then
    return 0
  fi
  return 1
}

# ------------------------------------
# Local changes
# ------------------------------------

show_changed_files() {
  dots_git -c color.status=always --no-pager status --short --untracked-files=all
  echo "M modified, A added, D deleted, R renamed, ?? untracked."
  echo "Left column: staged. Right column: not staged."
}

# Ask what to do with local changes. The answer goes into CHANGE_ACTION.
choose_changes_action() {
  if confirm "Show changed files?"; then
    show_changed_files
  fi

  echo "stash   = save your changes so you can get them back later"
  echo "discard = throw away edits to tracked files (new files are kept)"
  echo "cancel  = stop and change nothing"

  local answer
  while true; do
    if ! read -rp "Changes: stash / discard / cancel [cancel]: " answer; then
      answer="cancel"
    fi

    # Just pressing Enter means cancel
    if [ -z "$answer" ]; then
      answer="cancel"
    fi

    if [ "$answer" = "stash" ] || [ "$answer" = "discard" ] || [ "$answer" = "cancel" ]; then
      CHANGE_ACTION="$answer"
      return 0
    fi

    echo "Please type stash, discard or cancel."
  done
}

stash_local_changes() {
  local stash_name
  stash_name="dotfiles-backup-$(date '+%Y%m%d-%H%M%S')"

  dots_git stash push --include-untracked -m "$stash_name"

  local stash_id
  stash_id="$(dots_git rev-parse refs/stash)"

  echo "Your changes are saved as: $stash_name"
  echo "To get them back later, run:"
  echo "  cd \"$DOTFILES\""
  echo "  git checkout \"$BRANCH\""
  echo "  git stash apply --index $stash_id"
}

# Throws away edits to tracked files. Untracked files are kept.
discard_local_changes() {
  dots_git restore --source=HEAD --staged --worktree -- .
}

# ------------------------------------
# Release notes
# ------------------------------------

show_release_notes() {
  show_loading "Checking release notes..."

  local notes=""
  if has_command gh; then
    # "|| true": missing notes are fine, we show the commit list instead.
    notes="$(gh release view --repo AvielSkrypnyk/dotfiles --json body --jq .body 2>/dev/null || true)"
  fi

  if [ -n "$notes" ]; then
    show_markdown "$notes"
  else
    echo "Release notes unavailable. See $RELEASES_URL"
    echo "Incoming commits:"
    dots_git --no-pager log --oneline "HEAD..$LATEST_COMMIT"
  fi
}

# ------------------------------------
# Config links
# ------------------------------------

unlink_configs() {
  show_loading "Removing old links..."
  stow --dir "$DOTFILES" --target "$HOME" --delete common unix "$OS_PACKAGE"
}

link_configs() {
  show_loading "Linking configs..."
  stow --dir "$DOTFILES" --target "$HOME" common unix "$OS_PACKAGE"
}

# ------------------------------------
# Update
# ------------------------------------

download_latest() {
  run_with_spinner "Downloading latest dotfiles..." dots_git fetch --quiet origin main
  LATEST_COMMIT="$(dots_git rev-parse FETCH_HEAD)"
}

switch_to_latest_main() {
  show_loading "Updating main..."

  if has_local_main; then
    dots_git checkout --quiet --no-overwrite-ignore main
  else
    dots_git checkout --quiet --no-overwrite-ignore -b main "$LATEST_COMMIT"
  fi

  # --ff-only: only move forward, never create a merge commit
  dots_git merge --quiet --ff-only --no-overwrite-ignore "$LATEST_COMMIT"
}

apply_update() {
  # If any step below fails, the script stops.
  # "trap ... EXIT" makes sure the config links are put back even then.
  trap link_configs EXIT
  unlink_configs

  if [ "$CHANGE_ACTION" = "stash" ]; then
    stash_local_changes
  elif [ "$CHANGE_ACTION" = "discard" ]; then
    discard_local_changes
  fi

  switch_to_latest_main
  link_configs

  # Everything worked, so the safety net is no longer needed
  trap - EXIT
}

update_dotfiles() {
  show_banner "Dots Update" "Aviel's Dots"

  if ! check_can_update; then
    return 1
  fi

  OS_PACKAGE="$(get_os_package)"

  local old_version
  old_version="$(get_local_version)"

  download_latest

  if local_main_is_ahead; then
    echo "Local main has commits that are not on GitHub. Update stopped." >&2
    return 1
  fi

  if is_up_to_date; then
    show_done "Already up to date ($old_version)."
    return 0
  fi

  echo "Current branch: $BRANCH"

  CHANGE_ACTION="keep"
  if has_local_changes; then
    echo "Local changes found."
    choose_changes_action
  fi

  if [ "$CHANGE_ACTION" = "cancel" ]; then
    echo "Cancelled. Your files are unchanged."
    return 0
  fi

  show_release_notes

  echo "Update will switch to main. Changes on other branches stay on those branches."
  if ! confirm "Update now?"; then
    echo "Cancelled. Your files are unchanged."
    return 0
  fi

  apply_update

  local new_version
  new_version="$(get_local_version)"
  show_done "Aviel's Dots updated: $old_version -> $new_version"
  echo "Restart your terminal to load the changes."
}

# ------------------------------------
# Startup check
# ------------------------------------

# Ask to update only when GitHub has a newer version. Stays quiet otherwise.
ask_to_update() {
  if ! is_terminal; then
    return 0
  fi

  local local_version
  local remote_version
  local_version="$(get_local_version)"
  remote_version="$(get_remote_version)"

  # Offline
  if [ -z "$remote_version" ]; then
    return 0
  fi

  # Already up to date
  if [ "$remote_version" = "$local_version" ]; then
    return 0
  fi

  echo "Aviel's Dots update available: $local_version -> $remote_version"

  local answer
  if ! read -rp "Do you want to update now? [Y/n] " answer; then
    return 0
  fi

  case "$answer" in
    "" | y | Y | yes | Yes | YES) update_dotfiles ;;
    *) echo "Skipped. Run dots-update when you are ready." ;;
  esac
}

main() {
  # "${1:-}" is the first argument, or empty when there is none
  local option="${1:-}"

  if [ -z "$option" ]; then
    update_dotfiles
  elif [ "$option" = "--ask" ]; then
    ask_to_update
  else
    echo "Usage: dots-update [--ask]" >&2
    return 2
  fi
}

# Bash reads this whole { } block before running it.
# That matters because the update can replace this file while it runs.
{
  main "$@"
  exit
}
