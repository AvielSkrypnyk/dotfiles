# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles
# Updates your dotfiles from GitHub.
#
#   dots-update                       update now
#   dots-update -Ask                  only ask when a new version exists (used at startup)
#   dots-update.ps1 -InstallProfile   run so new or moved commands reach your profile
param(
    [switch]$Ask,
    [switch]$InstallProfile
)

$ErrorActionPreference = "Stop"

# The repo folder is three folders above this script.
$Dotfiles = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
$ConfigDir = Join-Path $HOME ".config"
$RemoteVersionUrl = "https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/VERSION"
$ReleasesUrl = "https://github.com/AvielSkrypnyk/dotfiles/releases"

# Folders whose contents get linked into ~/.config
$ConfigFolders = @(
    (Join-Path $Dotfiles "common\.config"),
    (Join-Path $Dotfiles "windows\.config")
)

# Windows PowerShell 5.1 ("Desktop") only runs on Windows.
# PowerShell 7 tells us with $IsWindows.
$OnWindows = $false
if ($PSVersionTable.PSEdition -eq "Desktop") {
    $OnWindows = $true
}
elseif ($IsWindows) {
    $OnWindows = $true
}

. (Join-Path $Dotfiles "bootstrap\lib\helpers.ps1")

# ------------------------------------
# Small helpers
# ------------------------------------

# Run git inside the dotfiles folder and stop when it fails.
#   Invoke-DotsGit status --short
function Invoke-DotsGit {
    # Collect every word after the function name into $Arguments
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

    $Output = & git -C $Dotfiles @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "git $($Arguments -join ' ') failed. Update stopped."
    }
    return $Output
}

# Are we running in a terminal where we can ask questions?
function Test-IsTerminal {
    if ([Console]::IsInputRedirected) {
        return $false
    }
    if ([Console]::IsOutputRedirected) {
        return $false
    }
    return $true
}

# Ask a yes/no question. Only "y" or "yes" counts as yes.
function Confirm-Step {
    param([string]$Question)

    $Answer = Read-Host "$Question [y/N]"
    if ($Answer -eq "y" -or $Answer -eq "yes") {
        return $true
    }
    return $false
}

function Get-LocalVersion {
    $Version = Get-Content (Join-Path $Dotfiles "VERSION") -Raw
    return $Version.Trim()
}

# Returns the newest version on GitHub, or nothing when offline.
function Get-RemoteVersion {
    try {
        $Version = Invoke-RestMethod $RemoteVersionUrl -TimeoutSec 3
        return $Version.Trim()
    }
    catch {
        return $null
    }
}

# Print Markdown with colors when bat is installed, as plain text otherwise.
function Show-Markdown {
    param([string[]]$Text)

    if (Test-Command "bat") {
        $Text | & bat --paging=never --style=plain --language=md | Out-Host
    }
    else {
        foreach ($Line in $Text) {
            Write-Host $Line
        }
    }
}

# ------------------------------------
# Checks
# ------------------------------------

# Stop early when the update can't run safely.
function Stop-IfCannotUpdate {
    if (-not (Test-Path (Join-Path $Dotfiles ".git"))) {
        throw "ZIP copies cannot update. Use a Git clone and keep your existing files as a backup."
    }
    if (-not (Test-IsTerminal)) {
        throw "Run dots-update in a terminal to confirm the update."
    }
}

function Get-CurrentBranch {
    $Branch = Invoke-DotsGit branch --show-current
    if (-not $Branch) {
        throw "Detached HEAD: switch to a branch first."
    }
    return $Branch
}

function Test-HasLocalMain {
    $MainBranch = Invoke-DotsGit branch --list main
    if ($MainBranch) {
        return $true
    }
    return $false
}

# Does local main have commits that GitHub doesn't have?
function Test-LocalMainIsAhead {
    param([string]$LatestCommit)

    if (-not (Test-HasLocalMain)) {
        return $false
    }

    # Exit code 0 means everything on local main is also on GitHub
    & git -C $Dotfiles merge-base --is-ancestor main $LatestCommit
    if ($LASTEXITCODE -eq 0) {
        return $false
    }
    return $true
}

function Test-IsUpToDate {
    param([string]$Branch, [string]$LatestCommit)

    $CurrentCommit = Invoke-DotsGit rev-parse HEAD
    if ($Branch -eq "main" -and $CurrentCommit -eq $LatestCommit) {
        return $true
    }
    return $false
}

function Test-HasLocalChanges {
    $Changes = Invoke-DotsGit status --porcelain=v1 --untracked-files=all
    if ($Changes) {
        return $true
    }
    return $false
}

# ------------------------------------
# Local changes
# ------------------------------------

function Show-ChangedFiles {
    Invoke-DotsGit -c color.status=always --no-pager status --short --untracked-files=all | Out-Host
    Write-Host "M modified, A added, D deleted, R renamed, ?? untracked."
    Write-Host "Left column: staged. Right column: not staged."
}

# Ask what to do with local changes: "stash", "discard" or "cancel".
function Select-ChangesAction {
    if (Confirm-Step "Show changed files?") {
        Show-ChangedFiles
    }

    Write-Host "stash   = save your changes so you can get them back later"
    Write-Host "discard = throw away edits to tracked files (new files are kept)"
    Write-Host "cancel  = stop and change nothing"

    while ($true) {
        $Answer = Read-Host "Changes: stash / discard / cancel [cancel]"

        # Just pressing Enter means cancel
        if (-not $Answer) {
            return "cancel"
        }

        if ($Answer -eq "stash" -or $Answer -eq "discard" -or $Answer -eq "cancel") {
            return $Answer.ToLower()
        }

        Write-Host "Please type stash, discard or cancel."
    }
}

function Save-LocalChanges {
    param([string]$Branch)

    $StashName = "dotfiles-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Invoke-DotsGit stash push --include-untracked -m $StashName | Out-Host
    $StashId = Invoke-DotsGit rev-parse refs/stash

    Write-Host "Your changes are saved as: $StashName"
    Write-Host "To get them back later, run:"
    Write-Host "  cd '$Dotfiles'"
    Write-Host "  git checkout '$Branch'"
    Write-Host "  git stash apply --index $StashId"
}

# Throws away edits to tracked files. Untracked files are kept.
function Remove-LocalChanges {
    Invoke-DotsGit restore --source=HEAD --staged --worktree -- . | Out-Host
}

# ------------------------------------
# Release notes
# ------------------------------------

# Returns the latest release notes from GitHub, or nothing.
function Get-ReleaseNotes {
    if (-not (Test-Command "gh")) {
        return $null
    }

    try {
        $Notes = & gh release view --repo AvielSkrypnyk/dotfiles --json body --jq .body 2>$null
    }
    catch {
        # Windows PowerShell 5.1 treats gh's error output as an error
        return $null
    }

    if ($LASTEXITCODE -ne 0) {
        return $null
    }
    return $Notes
}

function Show-ReleaseNotes {
    param([string]$LatestCommit)

    Show-Loading "Checking release notes..."
    $Notes = Get-ReleaseNotes

    if ($Notes) {
        Show-Markdown $Notes
    }
    else {
        Write-Host "Release notes unavailable. See $ReleasesUrl"
        Write-Host "Incoming commits:"
        Invoke-DotsGit --no-pager log --oneline "HEAD..$LatestCommit" | Out-Host
    }
}

# ------------------------------------
# Config links
# ------------------------------------

# Everything inside common\.config and windows\.config
function Get-ConfigItems {
    foreach ($Folder in $ConfigFolders) {
        if (Test-Path -LiteralPath $Folder -PathType Container) {
            Get-ChildItem -LiteralPath $Folder
        }
    }
}

# Is $Path a link we made to $Source? Your own files and links return $false.
function Test-IsOurLink {
    param([string]$Path, [string]$Source)

    $Item = Get-Item -LiteralPath $Path -Force

    if ($Item.LinkType -eq "Junction" -or $Item.LinkType -eq "SymbolicLink") {
        if ($Item.Target -contains $Source) {
            return $true
        }
        return $false
    }

    if ($Item.LinkType -eq "HardLink") {
        $PathHash = (Get-FileHash $Path).Hash
        $SourceHash = (Get-FileHash $Source).Hash
        if ($PathHash -eq $SourceHash) {
            return $true
        }
        return $false
    }

    return $false
}

function Remove-ConfigLinks {
    foreach ($Item in Get-ConfigItems) {
        $Path = Join-Path $ConfigDir $Item.Name

        if (-not (Test-Path -LiteralPath $Path)) {
            continue
        }

        if (Test-IsOurLink $Path $Item.FullName) {
            # Delete() removes only the link, not the files it points to
            (Get-Item -LiteralPath $Path -Force).Delete()
        }
    }
}

# Folders are linked with a junction, files with a hard link
# (a normal symlink would need admin rights or developer mode on Windows).
function Add-ConfigLinks {
    New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null

    foreach ($Item in Get-ConfigItems) {
        $Path = Join-Path $ConfigDir $Item.Name

        if (Test-Path -LiteralPath $Path) {
            continue
        }

        if ($Item.PSIsContainer) {
            New-Item -ItemType Junction -Path $Path -Target $Item.FullName | Out-Null
        }
        else {
            New-Item -ItemType HardLink -Path $Path -Target $Item.FullName | Out-Null
        }
    }
}

# Find which Starship style file starship.toml currently matches.
function Get-StarshipStyle {
    $Config = Join-Path $ConfigDir "starship.toml"
    if (-not (Test-Path $Config)) {
        return $null
    }

    $ConfigHash = (Get-FileHash $Config).Hash
    $Styles = Get-ChildItem (Join-Path $Dotfiles "common\.config\starship") -Filter "*.toml"

    foreach ($Style in $Styles) {
        if ((Get-FileHash $Style.FullName).Hash -eq $ConfigHash) {
            return $Style.FullName
        }
    }
    return $null
}

function Restore-StarshipStyle {
    param([string]$StylePath)

    # No style found means you have your own Starship config: leave it alone
    if (-not $StylePath) {
        return
    }
    if (-not (Test-Path $StylePath)) {
        return
    }

    $Config = Join-Path $ConfigDir "starship.toml"
    if (Test-Path $Config) {
        Remove-Item $Config -Force
    }
    New-Item -ItemType HardLink -Path $Config -Target $StylePath | Out-Null
}

# ------------------------------------
# Update
# ------------------------------------

# Download main from GitHub and return its newest commit.
function Get-LatestCommit {
    Invoke-WithSpinner "Downloading latest dotfiles..." {
        param($Path)
        git -C $Path fetch --quiet origin main
        if ($LASTEXITCODE -ne 0) {
            throw "Could not download main. Your files are unchanged."
        }
    } -ArgumentList $Dotfiles

    $LatestCommit = Invoke-DotsGit rev-parse FETCH_HEAD
    return $LatestCommit
}

function Switch-ToLatestMain {
    param([string]$LatestCommit)

    Show-Loading "Updating main..."

    if (Test-HasLocalMain) {
        Invoke-DotsGit checkout --quiet --no-overwrite-ignore main | Out-Host
    }
    else {
        Invoke-DotsGit checkout --quiet --no-overwrite-ignore -b main $LatestCommit | Out-Host
    }

    # --ff-only: only move forward, never create a merge commit
    Invoke-DotsGit merge --quiet --ff-only --no-overwrite-ignore $LatestCommit | Out-Host
}

function Update-ToLatestMain {
    param([string]$Branch, [string]$LatestCommit, [string]$Action)

    $StarshipStyle = Get-StarshipStyle

    try {
        Show-Loading "Removing old links..."
        Remove-ConfigLinks

        if ($Action -eq "stash") {
            Save-LocalChanges $Branch
        }
        elseif ($Action -eq "discard") {
            Remove-LocalChanges
        }

        Switch-ToLatestMain $LatestCommit
    }
    finally {
        # This runs even when a step above fails, so your configs are always linked again
        Show-Loading "Linking configs..."
        Add-ConfigLinks
        Restore-StarshipStyle $StarshipStyle
    }
}

function Update-Dotfiles {
    Show-Banner

    Stop-IfCannotUpdate
    $OldVersion = Get-LocalVersion
    $Branch = Get-CurrentBranch
    $LatestCommit = Get-LatestCommit

    if (Test-LocalMainIsAhead $LatestCommit) {
        throw "Local main has commits that are not on GitHub. Update stopped."
    }

    if (Test-IsUpToDate $Branch $LatestCommit) {
        Show-Done "Already up to date ($OldVersion)."
        return
    }

    Write-Host "Current branch: $Branch"

    $Action = "keep"
    if (Test-HasLocalChanges) {
        Write-Host "Local changes found."
        $Action = Select-ChangesAction
    }

    if ($Action -eq "cancel") {
        Write-Host "Cancelled. Your files are unchanged."
        return
    }

    Show-ReleaseNotes $LatestCommit

    Write-Host "Update will switch to main. Changes on other branches stay on those branches."
    if (-not (Confirm-Step "Update now?")) {
        Write-Host "Cancelled. Your files are unchanged."
        return
    }

    Update-ToLatestMain $Branch $LatestCommit $Action

    # Run the newly downloaded script, so new or moved commands reach your profile
    Show-Loading "Updating profile commands..."
    & (Join-Path $Dotfiles "common\scripts\dots-update\dots-update.ps1") -InstallProfile

    $NewVersion = Get-LocalVersion
    Show-Done "Aviel's Dots updated: $OldVersion -> $NewVersion"
    Write-Host "Restart your terminal to load the changes."
}

# ------------------------------------
# Startup check and PowerShell profile
# ------------------------------------

# Ask to update only when GitHub has a newer version. Stays quiet otherwise.
function Request-Update {
    if (-not (Test-IsTerminal)) {
        return
    }

    $LocalVersion = Get-LocalVersion
    $RemoteVersion = Get-RemoteVersion

    # Offline
    if (-not $RemoteVersion) {
        return
    }

    # Already up to date
    if ($RemoteVersion -eq $LocalVersion) {
        return
    }

    Write-Host "Aviel's Dots update available: $LocalVersion -> $RemoteVersion"
    $Answer = Read-Host "Do you want to update now? [Y/n]"

    # Just pressing Enter means yes
    if (-not $Answer -or $Answer -eq "y" -or $Answer -eq "yes") {
        Update-Dotfiles
    }
    else {
        Write-Host "Skipped. Run dots-update when you are ready."
    }
}

# Commands added to your profile: name -> script inside the dotfiles folder.
# Add a line here to get a new command after the next update.
$ProfileCommands = [ordered]@{
    "dots-update"    = "common\scripts\dots-update\dots-update.ps1"
    "starship-style" = "common\scripts\starship-style\starship-style.ps1"
    "start-apps"     = "windows\scripts\start-apps\start-apps.ps1"
}

# Write "function <name> { & '<path>' @args }" to the profile.
# An old line for the same command is replaced in place, so moved scripts keep working.
function Set-ProfileCommand {
    param([string]$Name, [string]$ScriptPath)

    # A ' inside single quotes is written as ''
    $QuotedPath = $ScriptPath.Replace("'", "''")
    $NewLine = "function $Name { & '$QuotedPath' @args }"

    $Lines = @(Get-Content $PROFILE)
    $Found = $false
    $NewLines = foreach ($Line in $Lines) {
        if ($Line -match "^function $Name \{") {
            $Found = $true
            $NewLine
        }
        else {
            $Line
        }
    }

    if (-not $Found) {
        Add-Content $PROFILE "`n$NewLine"
    }
    elseif ($Lines -notcontains $NewLine) {
        Set-Content $PROFILE $NewLines
    }
}

# Add the profile commands and the startup check to your profile.
function Add-ToProfile {
    $ProfileFolder = Split-Path $PROFILE -Parent
    New-Item -ItemType Directory -Force -Path $ProfileFolder | Out-Null

    if (-not (Test-Path $PROFILE)) {
        New-Item -ItemType File -Path $PROFILE | Out-Null
    }

    foreach ($Name in $ProfileCommands.Keys) {
        $ScriptPath = Join-Path $Dotfiles $ProfileCommands[$Name]
        Set-ProfileCommand $Name $ScriptPath
    }

    # [string] turns an empty profile into "" so the check below works
    $Content = [string](Get-Content $PROFILE -Raw)

    if ($Content -notmatch "dots-update -Ask") {
        Add-Content $PROFILE "`ndots-update -Ask"
    }
}

# ------------------------------------
# Start
# ------------------------------------

if ($InstallProfile) {
    Add-ToProfile
}
elseif (-not $OnWindows) {
    # On Linux and macOS the Bash version does the work
    $BashScript = Join-Path $PSScriptRoot "dots-update"

    if ($Ask) {
        & bash $BashScript --ask
    }
    else {
        & bash $BashScript
    }

    if ($LASTEXITCODE -ne 0) {
        throw "dots-update failed. See the error above."
    }
}
elseif ($Ask) {
    Request-Update
}
else {
    Update-Dotfiles
}
