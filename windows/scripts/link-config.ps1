# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles

# Points bat and psmux at the repo configs and copies Catppuccin themes into btop.
# Run it again after changing a theme.

$ErrorActionPreference = "Stop"

$Dotfiles = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
. (Join-Path $Dotfiles "bootstrap\lib\helpers.ps1")

function Set-BatConfig {
    $BatDirectory = Join-Path $Dotfiles "common\.config\bat"
    $BatConfig = Join-Path $BatDirectory "config"

    # bat reads these variables to find its config file and themes folder.
    # "Process" applies now, "User" keeps it for new terminals.
    [Environment]::SetEnvironmentVariable("BAT_CONFIG_DIR", $BatDirectory, "Process")
    [Environment]::SetEnvironmentVariable("BAT_CONFIG_PATH", $BatConfig, "Process")
    [Environment]::SetEnvironmentVariable("BAT_CONFIG_DIR", $BatDirectory, "User")
    [Environment]::SetEnvironmentVariable("BAT_CONFIG_PATH", $BatConfig, "User")

    Show-Loading "Building bat theme cache"
    bat cache --build
    if ($LASTEXITCODE -ne 0) {
        throw "Could not build bat's theme cache."
    }
}

function Set-PsmuxConfig {
    $PsmuxConfig = Join-Path $Dotfiles "common\.config\tmux\tmux.conf"
    if (-not (Test-Path $PsmuxConfig -PathType Leaf)) {
        throw "psmux config not found: $PsmuxConfig"
    }

    [Environment]::SetEnvironmentVariable("PSMUX_CONFIG_FILE", $PsmuxConfig, "Process")
    [Environment]::SetEnvironmentVariable("PSMUX_CONFIG_FILE", $PsmuxConfig, "User")
}

# Keeps a different existing file as a .bak backup. An identical file is
# removed instead, because it may be an old hard link to the repo file.
function Backup-Or-RemoveFile {
    param([string]$Target, [string]$Source)

    if (-not (Test-Path $Target)) {
        return
    }

    $TargetHash = (Get-FileHash $Target).Hash
    $SourceHash = (Get-FileHash $Source).Hash

    if ($TargetHash -eq $SourceHash) {
        Remove-Item $Target -Force
    }
    else {
        $Date = Get-Date -Format "yyyyMMdd-HHmmss"
        $Backup = "$Target.$Date.bak"
        Move-Item $Target $Backup
        Write-Host "[BACKUP] $Backup" -ForegroundColor Yellow
    }
}

function Copy-BtopThemes {
    $BtopPath = Get-ScoopPackagePath "btop"
    if (-not $BtopPath) {
        throw "btop is not installed. Install it with: scoop install btop"
    }

    Show-Loading "Copying btop themes"
    $BtopThemes = Join-Path $Dotfiles "common\.config\btop\themes"
    $Themes = Get-ChildItem $BtopThemes -Filter "*.theme"

    foreach ($Theme in $Themes) {
        $Target = Join-Path $BtopPath "themes\$($Theme.Name)"
        Backup-Or-RemoveFile $Target $Theme.FullName
        Copy-Item $Theme.FullName $Target
        Write-Host "[OK] $($Theme.Name)" -ForegroundColor Green
    }
}

# The installer already shows its own banner
if (-not $env:DOTS_INSTALLING) {
    Show-Banner
}

Set-BatConfig
Set-PsmuxConfig
Copy-BtopThemes
