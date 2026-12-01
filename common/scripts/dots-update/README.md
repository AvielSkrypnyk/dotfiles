# dots-update

Updates your `~/dotfiles` Git checkout to the latest `main`.
It doesn't reinstall packages.

```sh
dots-update
```

| File | Used on |
| --- | --- |
| `dots-update` | Linux, macOS (zsh `dots-update` calls it) |
| `dots-update.ps1` | Windows |

## What it does

1. Downloads the latest `main`.
2. If you have local changes, shows them and asks: **stash**, **discard**, or **cancel**.
3. Shows the release notes.
4. Asks **Update now? [y/N]**. Nothing changes before you answer `y`.
5. Updates and relinks your configs.

## Changed files

```text
 M config      modified (not staged)
M  config      modified (staged)
 D old.conf    deleted
?? new.conf    new, untracked
```

Left column = staged, right column = not staged.

## Stash or discard

- **Stash**: saves your changes as `dotfiles-backup-<date>-<time>`.
  Get them back with:

  ```sh
  git stash list
  git stash apply --index <stash-id>
  ```

- **Discard**: deletes edits to tracked files. New untracked files are kept.
- **Cancel**: changes nothing.

## Startup check

When you open a terminal:

```text
Aviel's Dots update available: v2.2.0 -> v2.3.0
Do you want to update now? [Y/n]
```

It stays quiet when you're offline or already up to date.

Installed PowerShell after your dotfiles, or a command is missing? Run once:

```powershell
& "$HOME\dotfiles\common\scripts\dots-update\dots-update.ps1" -InstallProfile
```

This adds `dots-update`, `starship-style`, and `start-apps` to your profile.
Every Windows update reruns it, so new or moved commands just work.

## Editing the scripts

- Step order: `update_dotfiles` (`.sh`) or `Update-Dotfiles` (`.ps1`).
- New PowerShell command: add it to `$ProfileCommands` in `dots-update.ps1`.
- Banner and loading spinner: `bootstrap/lib/helpers.sh` and `helpers.ps1`.
- Keep the **Update now?** question before any stash, discard, or branch switch.
