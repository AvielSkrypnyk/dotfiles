# Dotfiles

Personal configuration files managed with GNU Stow on macOS/Linux
and native Windows junctions on Windows.

## Structure

<!-- STRUCTURE -->
```text
dotfiles/
├── bootstrap/
│   ├── lib/
│   │   ├── helpers.ps1
│   │   └── helpers.sh
│   ├── install-linux.sh
│   ├── install-macos.sh
│   └── install.ps1
│
├── common/
│   ├── .config/
│   │   ├── bat/
│   │   │   ├── themes/
│   │   │   │   ├── Catppuccin Frappe.tmTheme
│   │   │   │   ├── Catppuccin Latte.tmTheme
│   │   │   │   ├── Catppuccin Macchiato.tmTheme
│   │   │   │   ├── Catppuccin Mocha.tmTheme
│   │   │   │   └── LICENSE
│   │   │   └── config
│   │   │
│   │   ├── btop/
│   │   │   ├── themes/
│   │   │   │   ├── catppuccin_frappe.theme
│   │   │   │   ├── catppuccin_latte.theme
│   │   │   │   ├── catppuccin_macchiato.theme
│   │   │   │   └── catppuccin_mocha.theme
│   │   │   └── btop.conf
│   │   │
│   │   ├── cava/
│   │   │   ├── shaders/
│   │   │   │   ├── bar_spectrum.frag
│   │   │   │   ├── eye_of_phi.frag
│   │   │   │   ├── northern_lights.frag
│   │   │   │   ├── orion_circle.frag
│   │   │   │   ├── orion_circle_rotate.frag
│   │   │   │   ├── orion_saturn_core.frag
│   │   │   │   ├── orion_saturn_subring.frag
│   │   │   │   ├── pass_through.vert
│   │   │   │   ├── spectrogram.frag
│   │   │   │   └── winamp_line_style_spectrum.frag
│   │   │   │
│   │   │   ├── themes/
│   │   │   │   ├── frappe.cava
│   │   │   │   ├── latte.cava
│   │   │   │   ├── macchiato.cava
│   │   │   │   ├── mocha.cava
│   │   │   │   ├── solarized_dark.cava
│   │   │   │   └── tricolor.cava
│   │   │   └── config
│   │   │
│   │   ├── fastfetch/
│   │   │   └── config.jsonc
│   │   │
│   │   ├── htop/
│   │   │   └── htoprc
│   │   │
│   │   ├── neofetch/
│   │   │   └── config.conf
│   │   │
│   │   ├── starship/
│   │   │   ├── default.toml
│   │   │   ├── kali.toml
│   │   │   └── sunset.toml
│   │   │
│   │   └── tmux/
│   │       └── tmux.conf
│   │
│   ├── bin/
│   │   ├── dots-update
│   │   ├── dots-version
│   │   ├── qobuz-meta
│   │   └── starship-style
│   │
│   ├── scripts/
│   │   ├── bunq/
│   │   │   ├── bunq-suite/
│   │   │   │   ├── Bunq.Cli/
│   │   │   │   │   ├── Commands/
│   │   │   │   │   │   ├── ContextPathCommand.cs
│   │   │   │   │   │   ├── LoginCommand.cs
│   │   │   │   │   │   ├── MenuCommand.cs
│   │   │   │   │   │   └── ResetCommand.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Constants/
│   │   │   │   │   │   ├── CliConstants.cs
│   │   │   │   │   │   ├── CliMessages.cs
│   │   │   │   │   │   └── LoginFlagsParserServiceConstants.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Helpers/
│   │   │   │   │   │   ├── ColorConsole.cs
│   │   │   │   │   │   └── MaskedInputReader.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Models/
│   │   │   │   │   │   ├── HandshakeStep.cs
│   │   │   │   │   │   └── LoginSettings.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Services/
│   │   │   │   │   │   ├── ApiKeyProviderService.cs
│   │   │   │   │   │   └── LoginFlagsParserService.cs
│   │   │   │   │   ├── Bunq.Cli.csproj
│   │   │   │   │   └── Program.cs
│   │   │   │   │
│   │   │   │   ├── Bunq.Core/
│   │   │   │   │   ├── Common/
│   │   │   │   │   │   ├── MessageTypeEnum.cs
│   │   │   │   │   │   └── OperationResult.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Interfaces/
│   │   │   │   │   │   ├── IBunqApiService.cs
│   │   │   │   │   │   ├── IBunqContextRepository.cs
│   │   │   │   │   │   └── IRsaService.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Models/
│   │   │   │   │   │   ├── BunqContext.cs
│   │   │   │   │   │   ├── InstallationModels.cs
│   │   │   │   │   │   ├── KeyPair.cs
│   │   │   │   │   │   └── SessionInfo.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Services/
│   │   │   │   │   │   └── BunqLoginService.cs
│   │   │   │   │   └── Bunq.Core.csproj
│   │   │   │   │
│   │   │   │   ├── Bunq.Infrastructure/
│   │   │   │   │   ├── Models/
│   │   │   │   │   │   ├── BunqErrorResponseModel.cs
│   │   │   │   │   │   ├── InstallationResponseModel.cs
│   │   │   │   │   │   └── SessionResponseModel.cs
│   │   │   │   │   │
│   │   │   │   │   ├── Services/
│   │   │   │   │   │   ├── BunqApi/
│   │   │   │   │   │   │   ├── BunqApiHttpClient.cs
│   │   │   │   │   │   │   └── BunqApiService.cs
│   │   │   │   │   │   │
│   │   │   │   │   │   ├── Persistence/
│   │   │   │   │   │   │   ├── ContextFileSecurityService.cs
│   │   │   │   │   │   │   ├── IContextFilePermissionStrategy.cs
│   │   │   │   │   │   │   ├── IContextFileSecurityService.cs
│   │   │   │   │   │   │   ├── IOperatingSystemService.cs
│   │   │   │   │   │   │   ├── JsonFileBunqContextRepository.cs
│   │   │   │   │   │   │   ├── OperatingSystemService.cs
│   │   │   │   │   │   │   ├── UnixContextFilePermissionStrategy.cs
│   │   │   │   │   │   │   └── WindowsContextFilePermissionStrategy.cs
│   │   │   │   │   │   │
│   │   │   │   │   │   └── Security/
│   │   │   │   │   │       └── RsaService.cs
│   │   │   │   │   └── Bunq.Infrastructure.csproj
│   │   │   │   │
│   │   │   │   ├── Bunq.Tests/
│   │   │   │   │   ├── Infrastructure/
│   │   │   │   │   │   ├── JsonFileBunqContextRepositoryTests.cs
│   │   │   │   │   │   └── RsaServiceTests.cs
│   │   │   │   │   ├── AssemblyInfo.cs
│   │   │   │   │   └── Bunq.Tests.csproj
│   │   │   │   └── bunq-suite.sln
│   │   │   ├── bunq.ps1
│   │   │   ├── bunq.sh
│   │   │   └── README.md
│   │   │
│   │   ├── dots-update/
│   │   │   ├── dots-update
│   │   │   ├── dots-update.ps1
│   │   │   └── README.md
│   │   │
│   │   ├── dots-version/
│   │   │   ├── dots-version
│   │   │   └── dots-version.ps1
│   │   │
│   │   ├── flac/
│   │   │   └── qobuz-meta/
│   │   │       ├── qobuz-meta
│   │   │       ├── README.md
│   │   │       └── requirements.txt
│   │   │
│   │   └── starship-style/
│   │       ├── starship-style
│   │       └── starship-style.ps1
│   ├── .stow-local-ignore
│   └── .zshrc
│
├── docs/
│   ├── images/
│   │   └── starship/
│   │       ├── default.png
│   │       ├── kali.png
│   │       └── sunset.png
│   ├── releases.md
│   ├── skhd.md
│   ├── starship.md
│   └── whkd.md
│
├── linux/
│   └── .config/
│       └── hypr/
│           ├── hyprland.lua
│           ├── monitors.conf
│           └── workspaces.conf
│
├── macos/
│   ├── .config/
│   │   ├── skhd/
│   │   │   └── skhdrc
│   │   │
│   │   └── yabai/
│   │       └── yabairc
│   │
│   ├── bin/
│   │   └── wallpaper-switcher
│   │
│   ├── scripts/
│   │   └── wallpaper-switcher/
│   │       ├── README.md
│   │       └── wallpaper-switcher
│   ├── .stow-local-ignore
│   └── .zprofile
│
├── unix/
│   ├── .config/
│   │   └── kitty/
│   │       ├── themes/
│   │       │   ├── frappe.conf
│   │       │   ├── latte.conf
│   │       │   ├── macchiato.conf
│   │       │   └── mocha.conf
│   │       └── kitty.conf
│   └── .stow-local-ignore
│
└── windows/
    ├── .config/
    │   ├── komorebi/
    │   │   ├── applications.json
    │   │   └── komorebi.json
    │   └── whkdrc
    │
    └── scripts/
        ├── komorebi/
        │   ├── README.md
        │   └── start-komorebi.ps1
        │
        ├── start-apps/
        │   ├── apps.json
        │   ├── README.md
        │   └── start-apps.ps1
        └── link-config.ps1
```
<!-- /STRUCTURE -->

## Automatic Releases

Releases are automatic, starting with
[v2.0.0](https://github.com/AvielSkrypnyk/dotfiles/releases/tag/v2.0.0).
After a squash merge to `main` passes Quality checks, the PR title sets the
version: `fix:` → patch, `feat:` → minor, `feat!:` → major. Other types such as
`chore:` or `docs:` don't release.

```mermaid
flowchart LR
    PR[PR with valid title] --> Merge[Squash merge to main]
    Merge --> Quality{Quality passes?}
    Quality -->|No| Stop[No release]
    Quality -->|Yes| Version[Set next version from PR title]
    Version --> Release[Tag and publish release]
```

Full details: [releases](docs/releases.md).

## Overview

- `common` contains shared configurations and utilities
- `unix` contains Linux/macOS shared configurations
- `linux` contains Linux-specific configurations
- `macos` contains macOS-specific configurations
- `windows` contains Windows-specific configurations
- `bootstrap` contains machine provisioning scripts
- `docs` contains reference guides for the configurations

---

## Quick Install

### Linux

Supports:

- Ubuntu
- Debian
- Fedora
- Arch Linux

```sh
curl -fsSL https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/bootstrap/install-linux.sh | bash
```

### macOS

```sh
curl -fsSL https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/bootstrap/install-macos.sh | bash
```

### Windows

```powershell
irm https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/bootstrap/install.ps1 | iex
```

---

## Updating

When you open zsh or PowerShell, fastfetch runs and then dots checks GitHub for
a newer version. If there is one, you'll see:

```text
Aviel's Dots update available: v2.2.0 -> v2.3.0
Do you want to update now? [Y/n]
```

Press Enter or type `y` to update, or type `n` to skip this session. There's
no prompt when you're offline or already up to date. You can also update any time:

```sh
dots-update
```

The updater offers to show changed filenames, lets you choose stash, discard
tracked edits, or cancel, then shows release notes and asks for final
confirmation. Stashes are never restored automatically. Updates require a
Git checkout; ZIP downloads cannot update.

See the [dots-update guide](common/scripts/dots-update/README.md) for stash
recovery, the update flowchart, safety checks and PowerShell startup setup.

---

## What Gets Installed

### Shell

- zsh
- oh-my-zsh
- starship
- zsh-autosuggestions
- zsh-syntax-highlighting

### Terminal Utilities

- git
- curl
- wget
- stow
- fastfetch
- figlet (big text for the script banners; on Windows it comes from Scoop)
- bat
- btop
- htop

### Linux/macOS Shared Packages

- kitty
- tmux

### Fonts

- Hack Nerd Font

### Starship Styles

Run `starship-style` to choose a style, or `starship-style kali` to switch directly.

See the [full Starship guide](docs/starship.md) for details.

### Packages for macOS

- Homebrew
- yabai
- skhd

### Packages for Windows

- PowerShell 7
- Windows Terminal
- psmux (native Windows tmux-compatible multiplexer; no WSL required)
- komorebi
- whkd
- Scoop

Winget installs most packages; Scoop installs `btop` and `figlet`.
Edit `$WingetPackages` and `$ScoopPackages` in `bootstrap\install.ps1`.

## Git Configuration

Git user information is configured during bootstrap.

If no Git configuration exists, the installer will prompt for:

```text
Git user name
Git email
```

The values are written to the local machine and are not stored in this repository.

---

## Manual Installation

Clone the repository:

```sh
git clone https://github.com/AvielSkrypnyk/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### Manual macOS setup

```sh
stow common
stow unix
stow macos
```

### Manual Linux setup

```sh
stow common
stow unix
stow linux
```

### Manual Windows setup

Run:

```powershell
.\bootstrap\install.ps1
```

### bat

- Config: `common/.config/bat/config` (default: **Catppuccin Macchiato**)
- Themes: `common/.config/bat/themes` — Latte, Frappe, Macchiato, Mocha
  (from [Catppuccin for bat](https://github.com/catppuccin/bat))

To switch theme, edit the `--theme` line in `config`.

### btop

The four Catppuccin themes live in `common/.config/btop/themes`.
Pick one in btop's options menu.

### tmux and psmux

- Config: `common/.config/tmux/tmux.conf`, shared by tmux and psmux.
- Theme: Catppuccin Macchiato with a peach accent. The session pill turns
  red while the prefix key is pressed.
- Icons and rounded edges need a Nerd Font (Hack Nerd Font is installed).
- Reload a running session with `prefix` then `:source-file <path to tmux.conf>`.

### Windows: apply bat, psmux and btop config

```powershell
.\windows\scripts\link-config.ps1
```

- Points bat at the repo config (restart your terminal afterwards).
- Sets `PSMUX_CONFIG_FILE` to the shared tmux config for new terminals and
  psmux sessions, overriding any previous value.
- Copies the btop themes into Scoop's btop folder. A different existing
  theme with the same name is kept as a `.bak` file.

Rerun it after changing a btop theme.

---

## PATH

The following directories are automatically added when available:

```text
$HOME/bin
$HOME/.local/bin
$HOME/dotfiles/common/bin
$HOME/dotfiles/macos/bin
$HOME/dotfiles/linux/bin
```

---

## Scripts

Collection of small CLI utilities.

### dots-version

- [dots-version](common/scripts/dots-version/dots-version) -
  compares the local dotfiles version with the latest version on GitHub

### flac

- [qobuz-meta](common/scripts/flac/qobuz-meta/README.md) -
  processes `.flac` files and embeds metadata

### bunq

- [bunq-suite](common/scripts/bunq/README.md)
  small tool for bunq API authentication

### macOS scripts

- [wallpaper-switcher](macos/scripts/wallpaper-switcher/README.md) -
  random wallpaper setter

### Windows scripts

- [start-apps](windows/scripts/start-apps/README.md) -
  interactively start apps using Basic, Semi-Code, or Fully-Code profiles
- [komorebi](windows/scripts/komorebi/README.md) -
  helper script for komorebi startup manual

---

## Configuration Guides

Reference docs for the window management configs, including keybinding tables.

- [skhd](docs/skhd.md) -
  hotkey daemon driving the yabai window manager on macOS
- [whkd](docs/whkd.md) -
  hotkey daemon driving the komorebi window manager on Windows

---

## Notes

- `bin/` contains executables exposed through PATH
- `scripts/` contains source code and supporting files
- `.config/` mirrors the final configuration layout
- GNU Stow is used on macOS and Linux
- Windows uses junctions and hard links instead of symbolic links
- Starship loads the selected style from `~/.config/starship/`
- New machines can be provisioned using a single bootstrap command

---

## Environment

```text
Windows  -> PowerShell + Komorebi
macOS    -> iTerm2 + Yabai + skhd
Linux    -> Kitty

Shared   -> Neovim + Starship
Theme    -> Catppuccin Macchiato (Peach)
```

## Repository

<!-- STATS -->
```text
Commits     : 177
Open PRs    : 0
Last Update : 2026-12-10
```
<!-- /STATS -->
