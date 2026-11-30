# ====================================
# dots-update (PowerShell)
#
# Keeps Aviel's Dots up to date, like oh-my-zsh does.
#
#   dots-update                   update right now
#   dots-update -Ask              check for a new version and ask first
#                                 (pwsh runs this when it starts)
#   dots-update -InstallProfile   add dots-update to your PowerShell profile
#
# On macOS and Linux this file only runs the Bash version (dots-update),
# so zsh and pwsh behave the same. On Windows it does the work itself.
#
# How an update works on Windows:
#   1. Check that ~/dotfiles is a clean copy of main
#   2. Download the latest version from GitHub
#   3. Remove the old config links
#   4. Move ~/dotfiles to the new version
#   5. Link the configs again and restore your Starship style
# ====================================

param(
    [switch]$Ask,
    [switch]$InstallProfile
)

# ------------------------------------
# Settings
# ------------------------------------

$Dotfiles = Join-Path $HOME "dotfiles"
$ConfigDir = Join-Path $HOME ".config"
$RemoteVersionUrl = "https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/VERSION"

$ThisScript = $PSCommandPath
$BashScript = Join-Path $PSScriptRoot "dots-update"

# The banner title is this file's name with spaces instead of dashes: "dots update"
$BannerTitle = [IO.Path]::GetFileNameWithoutExtension($PSCommandPath) -replace "-", " "

# Windows PowerShell 5.1 has no $IsWindows, but only runs on Windows
$OnWindows = ($PSVersionTable.PSEdition -eq "Desktop") -or $IsWindows

# The config folders that get linked into ~/.config on Windows
$ConfigFolders = @(
    (Join-Path $Dotfiles "common\.config"),
    (Join-Path $Dotfiles "windows\.config")
)

$StarshipConfig = Join-Path $ConfigDir "starship.toml"
$StarshipStyles = Join-Path $Dotfiles "common\.config\starship"

# ------------------------------------
# PowerShell profile
# ------------------------------------

# Add the dots-update command and the startup question (only once)
function Add-ToProfile {
    if (-not (Test-Path $PROFILE)) {
        New-Item -ItemType File -Force -Path $PROFILE | Out-Null
    }

    $Content = "$(Get-Content $PROFILE -Raw)"

    if ($Content -notmatch "function dots-update") {
        Add-Content $PROFILE "`nfunction dots-update { & '$ThisScript' @args }"
    }

    if ($Content -notmatch "dots-update -Ask") {
        Add-Content $PROFILE "`ndots-update -Ask"
    }
}

# ------------------------------------
# Versions
# ------------------------------------

# The version on this computer, for example v2.2.0
function Get-LocalVersion {
    return (Get-Content (Join-Path $Dotfiles "VERSION") -Raw).Trim()
}

# The newest version on GitHub ($null when offline)
function Get-RemoteVersion {
    try {
        # -TimeoutSec 3 makes sure a slow network never blocks the terminal
        return (Invoke-RestMethod $RemoteVersionUrl -TimeoutSec 3).Trim()
    }
    catch {
        return $null
    }
}

# ------------------------------------
# Safety check
# ------------------------------------

# Only update a clean copy of main, so your own work is never touched
function Test-SafeToUpdate {
    if (-not (Test-Path (Join-Path $Dotfiles ".git"))) {
        return $false
    }

    $Branch = git -C $Dotfiles branch --show-current
    $Changes = git -C $Dotfiles status --porcelain --untracked-files=no

    if ($Branch -ne "main") {
        return $false
    }

    if ($Changes) {
        return $false
    }

    return $true
}

# ------------------------------------
# Config links (Windows)
# ------------------------------------

function Remove-ConfigLinks {
    foreach ($Folder in $ConfigFolders) {
        foreach ($Item in Get-ChildItem $Folder) {
            $Link = Join-Path $ConfigDir $Item.Name

            if (-not (Test-Path $Link)) {
                continue
            }

            # Only remove links. A real file or folder is yours, so leave it.
            $Existing = Get-Item $Link -Force
            if (-not $Existing.LinkType) {
                continue
            }

            # .Delete() removes only the link itself, never the files it points to
            $Existing.Delete()
        }
    }
}

function Add-ConfigLinks {
    New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null

    foreach ($Folder in $ConfigFolders) {
        foreach ($Item in Get-ChildItem $Folder) {
            $Link = Join-Path $ConfigDir $Item.Name

            # Something is already there (for example your own config): keep it
            if (Test-Path $Link) {
                continue
            }

            # Folders get a junction, files a hard link (no admin rights needed)
            if ($Item.PSIsContainer) {
                New-Item -ItemType Junction -Path $Link -Target $Item.FullName | Out-Null
            }
            else {
                New-Item -ItemType HardLink -Path $Link -Target $Item.FullName | Out-Null
            }
        }
    }
}

# ------------------------------------
# Starship style (Windows)
# ------------------------------------

# starship.toml is a hard link to one of the style files; find out which one
function Get-StarshipStyle {
    if (-not (Test-Path $StarshipConfig)) {
        return $null
    }

    $CurrentHash = (Get-FileHash $StarshipConfig).Hash

    foreach ($Style in Get-ChildItem $StarshipStyles -Filter *.toml) {
        if ((Get-FileHash $Style.FullName).Hash -eq $CurrentHash) {
            return $Style.FullName
        }
    }

    return $null
}

# Git replaces changed files, which breaks hard links, so link the style again
function Restore-StarshipStyle {
    param([string]$StylePath)

    # Unknown style means custom edits: leave starship.toml alone
    if (-not $StylePath) {
        return
    }

    # The style was removed upstream: leave starship.toml alone
    if (-not (Test-Path $StylePath)) {
        return
    }

    Remove-Item $StarshipConfig -Force
    New-Item -ItemType HardLink -Path $StarshipConfig -Target $StylePath | Out-Null
}

# ------------------------------------
# Update (Windows)
# ------------------------------------

function Update-Dotfiles {
    # Load colors, Show-Banner, Show-Loading and Show-Done
    . (Join-Path $Dotfiles "bootstrap\lib\helpers.ps1")

    # Show the banner with this script's name
    Show-Banner $BannerTitle "Aviel's Dots"

    # Step 1: Check that ~/dotfiles is a clean copy of main
    if (-not (Test-SafeToUpdate)) {
        Write-Host "~/dotfiles has local changes or is not on main, skipping update." -ForegroundColor Yellow
        return
    }

    $OldVersion = Get-LocalVersion

    # Remember the Starship style now, before git changes the style files
    $StarshipStyle = Get-StarshipStyle

    # Step 2: Download the latest version (nothing on disk changes yet)
    Show-Loading "Downloading latest dotfiles..."
    git -C $Dotfiles fetch --quiet origin main
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Download failed. Nothing was changed." -ForegroundColor Yellow
        return
    }

    # Your local main must not have commits that GitHub doesn't have
    git -C $Dotfiles merge-base --is-ancestor HEAD FETCH_HEAD
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Your local main has commits that are not on GitHub. Nothing was changed." -ForegroundColor Yellow
        return
    }

    # Step 3: Remove the old links, so configs deleted upstream leave nothing behind
    Show-Loading "Removing old links..."
    Remove-ConfigLinks

    # Step 4: Move ~/dotfiles to the new version
    git -C $Dotfiles merge --quiet --ff-only FETCH_HEAD
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Could not apply the update. Putting the old links back." -ForegroundColor Yellow
    }

    # Step 5: Link the configs again (also runs when step 4 failed)
    Show-Loading "Linking configs..."
    Add-ConfigLinks
    Restore-StarshipStyle $StarshipStyle
    Add-ToProfile

    $NewVersion = Get-LocalVersion

    if ($OldVersion -eq $NewVersion) {
        Show-Done "Aviel's Dots are up to date ($NewVersion)."
    }
    else {
        Show-Done "Aviel's Dots updated: $OldVersion -> $NewVersion"
        Write-Host "Restart your terminal to load the changes."
    }
}

# ------------------------------------
# Ask (when a terminal starts, Windows)
# ------------------------------------

function Request-Update {
    # Only ask in a real terminal, never inside scripts or pipes
    if ([Console]::IsInputRedirected) {
        return
    }

    # Don't bother you while you are working in ~/dotfiles
    if (-not (Test-SafeToUpdate)) {
        return
    }

    $LocalVersion = Get-LocalVersion
    $RemoteVersion = Get-RemoteVersion

    # Offline: stay quiet
    if (-not $RemoteVersion) {
        return
    }

    # Already up to date: stay quiet
    if ($RemoteVersion -eq $LocalVersion) {
        return
    }

    Write-Host ""
    Write-Host "Aviel's Dots update available: $LocalVersion -> $RemoteVersion"
    $Answer = Read-Host "Do you want to update now? [Y/n]"

    # Enter or y means yes, anything else means no
    if ($Answer -eq "" -or $Answer -eq "y" -or $Answer -eq "yes") {
        Update-Dotfiles
    }
    else {
        Write-Host "Skipped. Run dots-update when you are ready."
    }
}

# ------------------------------------
# Start
# ------------------------------------

if ($InstallProfile) {
    Add-ToProfile
    return
}

# macOS / Linux: let the Bash version do the work
if (-not $OnWindows) {
    if ($Ask) {
        & bash $BashScript --ask
    }
    else {
        & bash $BashScript
    }
    return
}

# Windows
if ($Ask) {
    Request-Update
}
else {
    Update-Dotfiles
}
