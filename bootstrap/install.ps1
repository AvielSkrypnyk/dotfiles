$Repo = "https://github.com/AvielSkrypnyk/dotfiles.git"
$Dotfiles = "$HOME\dotfiles"

# ------------------------------------
# Shared helpers
# ------------------------------------

# Use the local helpers when cloned; otherwise fetch them over the network
# so the piped "irm | iex" install keeps working.
$Helpers = if ($PSScriptRoot) { Join-Path $PSScriptRoot "lib\helpers.ps1" }

if ($Helpers -and (Test-Path $Helpers)) {
    . $Helpers
}
else {
    Invoke-Expression (
        Invoke-RestMethod "https://raw.githubusercontent.com/AvielSkrypnyk/dotfiles/main/bootstrap/lib/helpers.ps1"
    )
}

Show-Banner "Aviel's Dots" "Windows dotfiles bootstrap"

# ------------------------------------
# Package lists
# ------------------------------------

$WingetPackages = @(
    "Git.Git",
    "Starship.Starship",
    "Fastfetch-cli.Fastfetch",
    "nepnep.neofetch-win",
    "sharkdp.bat",
    "karlstav.cava",
    "Neovim.Neovim",
    "LGUG2Z.komorebi",
    "LGUG2Z.whkd",
    "Microsoft.WindowsTerminal",
    "Microsoft.PowerShell"
)

# Use Scoop for btop and for tools not available in Winget.
$ScoopPackages = @(
    "btop",
    "figlet"
)

# ------------------------------------
# Package helpers
# ------------------------------------

# Pick up newly installed commands without restarting this PowerShell session.
function Update-SessionPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$MachinePath;$UserPath"
}

# Scoop refuses to run as admin unless we pass -RunAsAdmin, so we check first.
function Test-IsAdmin {
    $Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $Principal = New-Object Security.Principal.WindowsPrincipal $Identity
    $AdminRole = [Security.Principal.WindowsBuiltInRole]::Administrator

    if ($Principal.IsInRole($AdminRole)) {
        return $true
    }
    return $false
}

function Install-ScoopIfMissing {
    if (Test-Command "scoop") {
        return
    }

    # Scoop needs an execution policy that allows scripts
    $Policy = (Get-ExecutionPolicy).ToString()
    $AllowedPolicies = @("Unrestricted", "RemoteSigned", "Bypass")
    if ($AllowedPolicies -notcontains $Policy) {
        Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
    }

    Show-Loading "Installing Scoop"

    # Download Scoop's installer and turn the text into a script we can run
    $InstallerText = Invoke-RestMethod "https://get.scoop.sh" -ErrorAction Stop
    $ScoopInstaller = [scriptblock]::Create($InstallerText)

    if (Test-IsAdmin) {
        & $ScoopInstaller -RunAsAdmin
    }
    else {
        & $ScoopInstaller
    }

    Update-SessionPath

    if (-not (Test-Command "scoop")) {
        throw "Scoop installation failed."
    }
}

function Install-ScoopPackageIfMissing {
    param([string]$Name)

    if (Get-ScoopPackagePath $Name) {
        Write-Host "[OK] Scoop $Name already installed" -ForegroundColor Green
        return
    }

    Show-Loading "Installing $Name with Scoop"
    & scoop install $Name

    if (-not (Get-ScoopPackagePath $Name)) {
        throw "Scoop failed to install $Name."
    }
}

function Install-WingetPackage {
    param([string]$Id)

    Invoke-WithSpinner "Installing $Id" {
        param($PackageId)
        winget install `
            --id $PackageId `
            --silent `
            --accept-package-agreements `
            --accept-source-agreements
    } -ArgumentList $Id
}

# bat and btop may already be installed another way (for example by Scoop).
# Then we skip them so you don't end up with two copies.
function Test-AlreadyInstalled {
    param([string]$Package)

    if ($Package -eq "sharkdp.bat") {
        return (Test-Command "bat.exe")
    }

    if ($Package -eq "btop") {
        if (Test-Command "btop.exe") {
            return $true
        }
        if (Test-Command "btop4win.exe") {
            return $true
        }
    }

    return $false
}

# ------------------------------------
# Install packages
# ------------------------------------

Show-Loading "Installing packages..."

Update-SessionPath
foreach ($Package in $WingetPackages) {
    if (Test-AlreadyInstalled $Package) {
        Write-Host "[OK] $Package already available" -ForegroundColor Green
        continue
    }

    Install-WingetPackage $Package
}

Update-SessionPath
Install-ScoopIfMissing
foreach ($Package in $ScoopPackages) {
    if (Test-AlreadyInstalled $Package) {
        Write-Host "[OK] $Package already available" -ForegroundColor Green
        continue
    }

    Install-ScoopPackageIfMissing $Package
}
Update-SessionPath

# ------------------------------------
# Reuse or clone dotfiles
# ------------------------------------

if (Test-Path $Dotfiles) {
    if (!(Test-Path (Join-Path $Dotfiles ".git"))) {
        throw "$Dotfiles already exists but is not a Git checkout. Move it aside before installing."
    }
    Show-Loading "Using existing checkout at $Dotfiles"
}
else {
    git clone --depth 1 $Repo $Dotfiles
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to clone dotfiles into $Dotfiles."
    }
}

# ------------------------------------
# Link helper
# ------------------------------------

function New-DotfileLink {
    param(
        [string]$Source,
        [string]$Target
    )

    $Parent = Split-Path $Target -Parent

    if (!(Test-Path $Parent)) {
        New-Item `
            -ItemType Directory `
            -Force `
            -Path $Parent | Out-Null
    }

    if (Test-Path $Target) {
        Remove-Item `
            -Path $Target `
            -Force `
            -Recurse
    }

    try {

        # Link the config into place: folders use a junction, files a hard link
        # (a plain symlink would need admin or developer mode on Windows)
        if ((Get-Item $Source).PSIsContainer) {

            New-Item `
                -ItemType Junction `
                -Path $Target `
                -Target $Source `
                -ErrorAction Stop | Out-Null

            Write-Host "[OK] Junction $Target" -ForegroundColor Green
        }
        else {

            New-Item `
                -ItemType HardLink `
                -Path $Target `
                -Target $Source `
                -ErrorAction Stop | Out-Null

            Write-Host "[OK] Link $Target" -ForegroundColor Green
        }

    }
    catch {

        Write-Host "[FAIL] $Target" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor DarkRed

    }
}

# ------------------------------------
# Create ~/.config
# ------------------------------------

New-Item `
    -ItemType Directory `
    -Force `
    -Path "$HOME\.config" | Out-Null

# ------------------------------------
# Common configs
# ------------------------------------

$CommonConfig = Join-Path $Dotfiles "common\.config"

if (Test-Path $CommonConfig) {

    Get-ChildItem $CommonConfig | ForEach-Object {

        New-DotfileLink `
            -Source $_.FullName `
            -Target "$HOME\.config\$($_.Name)"
    }
}

# ------------------------------------
# Windows configs
# ------------------------------------

$WindowsConfig = Join-Path $Dotfiles "windows\.config"

if (Test-Path $WindowsConfig) {

    Get-ChildItem $WindowsConfig | ForEach-Object {

        New-DotfileLink `
            -Source $_.FullName `
            -Target "$HOME\.config\$($_.Name)"
    }
}

# ------------------------------------
# Bat config and btop theme links
# ------------------------------------

& (Join-Path $Dotfiles "windows\scripts\link-config.ps1")
if (!$?) {
    throw "Failed to configure bat and btop."
}

# ------------------------------------
# PowerShell Profile
# ------------------------------------

if (!(Test-Path $PROFILE)) {

    $ProfileDir = Split-Path $PROFILE -Parent

    if (!(Test-Path $ProfileDir)) {

        New-Item `
            -ItemType Directory `
            -Force `
            -Path $ProfileDir | Out-Null
    }

    New-Item `
        -ItemType File `
        -Force `
        -Path $PROFILE | Out-Null
}

$ProfileContent = Get-Content `
    $PROFILE `
    -Raw `
    -ErrorAction SilentlyContinue

# Ask which Starship style to use (~/.config/starship.toml links to it)
$StarshipStylePath = Join-Path $Dotfiles "common\scripts\starship-style\starship-style.ps1"

# Runs the Starship style script
& $StarshipStylePath

if ($ProfileContent -notmatch "function starship-style") {

    Add-Content `
        -Path $PROFILE `
        -Value "`nfunction starship-style { & '$StarshipStylePath' @args }`n"
}

if ($ProfileContent -notmatch "function start-apps") {

    Add-Content `
        -Path $PROFILE `
        -Value "`nfunction start-apps { & '$Dotfiles\common\scripts\start-apps\start-apps.ps1' @args }`n"
}

if ($ProfileContent -notmatch "starship init powershell") {

    Add-Content `
        -Path $PROFILE `
        -Value "`nInvoke-Expression (& starship init powershell)`n"
}

if ($ProfileContent -notmatch "Get-Command fastfetch") {

    Add-Content `
        -Path $PROFILE `
        -Value "`nif (Get-Command fastfetch -ErrorAction SilentlyContinue) {`n    fastfetch`n}`n"
}

# Add the dots-update command and the "ask to update" check (after fastfetch)
$DotsUpdatePath = Join-Path $Dotfiles "common\scripts\dots-update\dots-update.ps1"
& $DotsUpdatePath -InstallProfile

# This installer may run in Windows PowerShell 5, which has its own profile.
# Also add dots-update to the pwsh (PowerShell 7) profile.
if ($PSVersionTable.PSEdition -eq "Desktop" -and (Get-Command pwsh -ErrorAction SilentlyContinue)) {
    pwsh -NoProfile -File $DotsUpdatePath -InstallProfile
}

# ------------------------------------
# Windows Terminal Theme
# ------------------------------------

$SettingsPath =
"$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"

$WindowsTerminalPowerShellSource = "Windows.Terminal.PowershellCore"
$PowerShellCommandline = "pwsh.exe -NoLogo"
$PwshCommandlinePattern = "(^|[\\/])pwsh(\.exe)?(\s|$)"

if (Test-Path $SettingsPath) {

    try {

        # Merge our theme into the existing settings instead of overwriting them
        $Settings =
            Get-Content $SettingsPath -Raw |
            ConvertFrom-Json

        if ($null -eq $Settings.schemes) {
            $Settings.schemes = @()
        }

        $CatppuccinExists =
            $Settings.schemes |
            Where-Object {
                $_.name -eq "Catppuccin Macchiato"
            }

        if (-not $CatppuccinExists) {

            $CatppuccinScheme = [PSCustomObject]@{
                name                = "Catppuccin Macchiato"

                background          = "#24273A"
                foreground          = "#CAD3F5"

                black               = "#494D64"
                red                 = "#ED8796"
                green               = "#A6DA95"
                yellow              = "#EED49F"
                blue                = "#8AADF4"
                purple              = "#C6A0F6"
                cyan                = "#8BD5CA"
                white               = "#B8C0E0"

                brightBlack         = "#5B6078"
                brightRed           = "#ED8796"
                brightGreen         = "#A6DA95"
                brightYellow        = "#EED49F"
                brightBlue          = "#8AADF4"
                brightPurple        = "#C6A0F6"
                brightCyan          = "#8BD5CA"
                brightWhite         = "#A5ADCB"

                cursorColor         = "#F4DBD6"
                selectionBackground = "#5B6078"
            }

            $Settings.schemes += $CatppuccinScheme
        }

        if (-not $Settings.profiles.defaults) {
            $Settings.profiles | Add-Member `
                -Name defaults `
                -MemberType NoteProperty `
                -Value ([PSCustomObject]@{})
        }

        $Settings.profiles.defaults |
            Add-Member `
            -MemberType NoteProperty `
            -Name colorScheme `
            -Value "Catppuccin Macchiato" `
            -Force

        $Settings.profiles.defaults |
            Add-Member `
            -MemberType NoteProperty `
            -Name font `
            -Value ([PSCustomObject]@{
                face = "Hack Nerd Font Mono"
            }) `
            -Force

        $PowerShellProfile =
            $Settings.profiles.list |
            Where-Object {
                $_.source -eq $WindowsTerminalPowerShellSource
            } |
            Select-Object -First 1

        if (-not $PowerShellProfile) {
            $PowerShellProfile =
                $Settings.profiles.list |
                Where-Object {
                    $_.commandline -match $PwshCommandlinePattern
                } |
                Select-Object -First 1
        }

        if ($PowerShellProfile) {
            if ($PowerShellProfile.PSObject.Properties.Name -contains "commandline") {
                $PowerShellProfile.commandline = $PowerShellCommandline
            }
            else {
                $PowerShellProfile |
                    Add-Member `
                    -MemberType NoteProperty `
                    -Name commandline `
                    -Value $PowerShellCommandline
            }
        }
        else {
            Write-Host "[WARN] PowerShell profile not found in Windows Terminal settings" -ForegroundColor Yellow
        }

        # -Depth 100 keeps the whole settings tree intact when saving back
        $Settings |
            ConvertTo-Json -Depth 100 |
            Set-Content $SettingsPath

        Write-Host "[OK] Windows Terminal configured" -ForegroundColor Green

    }
    catch {

        Write-Host "[WARN] Failed to configure Windows Terminal" -ForegroundColor Yellow
        Write-Host $_.Exception.Message -ForegroundColor DarkYellow

    }
}

# ------------------------------------
# Komorebi Autostart
# ------------------------------------

try {

    $Startup =
    "$HOME\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"

    # WScript.Shell (Windows Script Host COM) is used to create a .lnk shortcut.
    # This ensures Komorebi launches automatically at login
    $Shell = New-Object -ComObject WScript.Shell

    $Shortcut =
        $Shell.CreateShortcut("$Startup\Komorebi.lnk")

    $Shortcut.TargetPath = "conhost.exe"

    # Launch hidden via conhost --headless so no console window shows
    $Shortcut.Arguments =
        "--headless pwsh.exe -ExecutionPolicy Bypass -File `"$HOME\dotfiles\windows\scripts\komorebi\start-komorebi.ps1`""

    $Shortcut.WorkingDirectory =
        "$HOME\dotfiles"

    # 7 = minimized, a fallback so the window stays hidden if conhost doesn't
    $Shortcut.WindowStyle = 7

    $Shortcut.Save()

    Write-Host "[OK] Komorebi autostart configured" -ForegroundColor Green
}
catch {

    Write-Host "[WARN] Failed to configure Komorebi autostart" `
        -ForegroundColor Yellow

    Write-Host "Manually create a shortcut in:" `
        -ForegroundColor Cyan

    Write-Host "$HOME\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"
}

# ------------------------------------
# whkd Autostart
# ------------------------------------

try {

    $Startup =
    "$HOME\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"

    $WhkdPath =
        (Get-Command whkd.exe -ErrorAction SilentlyContinue).Source

    # Fall back to the bare name (resolved via PATH) if lookup failed
    if (-not $WhkdPath) {
        $WhkdPath = "whkd.exe"
    }

    $Shell = New-Object -ComObject WScript.Shell

    $Shortcut =
        $Shell.CreateShortcut("$Startup\whkd.lnk")

    # Launch hidden via conhost --headless so no console window shows
    $Shortcut.TargetPath = "conhost.exe"

    $Shortcut.Arguments =
        "--headless `"$WhkdPath`""

    $Shortcut.WorkingDirectory =
        "$HOME\dotfiles"

    # 7 = minimized, a fallback so the window stays hidden if conhost doesn't
    $Shortcut.WindowStyle = 7

    $Shortcut.Save()

    Write-Host "[OK] whkd autostart configured" -ForegroundColor Green
}
catch {

    Write-Host "[WARN] Failed to configure whkd autostart" `
        -ForegroundColor Yellow

    Write-Host "Manually create a shortcut in:" `
        -ForegroundColor Cyan

    Write-Host "$HOME\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"
}

# ------------------------------------
# Start-apps Autostart (optional)
# ------------------------------------

$EnableStartApps = Read-Host "Open start-apps (choose apps to start) at login? [y/N]"

if ($EnableStartApps -match '^[yY]') {

    try {

        $Startup =
        "$HOME\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"

        $Shell = New-Object -ComObject WScript.Shell

        $Shortcut =
            $Shell.CreateShortcut("$Startup\Start-apps.lnk")

        # No --headless here: the window must stay visible to choose a profile
        $Shortcut.TargetPath = "pwsh.exe"

        $Shortcut.Arguments =
            "-NoProfile -ExecutionPolicy Bypass -File `"$HOME\dotfiles\common\scripts\start-apps\start-apps.ps1`""

        $Shortcut.WorkingDirectory =
            "$HOME\dotfiles"

        $Shortcut.Save()

        if (Test-Path "$Startup\Auto-start.lnk") {
            Remove-Item "$Startup\Auto-start.lnk" -ErrorAction Stop
        }

        Write-Host "[OK] Start-apps autostart configured" -ForegroundColor Green
    }
    catch {

        Write-Host "[WARN] Failed to configure start-apps autostart" `
            -ForegroundColor Yellow
    }
}
else {

    Write-Host "[SKIP] Start-apps autostart" -ForegroundColor DarkGray
}

# ------------------------------------
# Git Configuration
# ------------------------------------

if (Test-Path "$HOME\.gitconfig") {

    try {
        git config --global user.name 2>$null | Out-Null
    }
    catch {

        Write-Host "[WARN] Invalid .gitconfig detected, removing it..." `
            -ForegroundColor Yellow

        Remove-Item "$HOME\.gitconfig" -Force
    }
}

$GitName = git config --global user.name 2>$null
$GitEmail = git config --global user.email 2>$null

if ([string]::IsNullOrWhiteSpace($GitName) -or
    [string]::IsNullOrWhiteSpace($GitEmail)) {

    Write-Host ""
    Write-Host "Git configuration" -ForegroundColor Cyan

    $GitName = Read-Host "Git user name"
    $GitEmail = Read-Host "Git email"

    git config --global user.name "$GitName"
    git config --global user.email "$GitEmail"
    git config --global init.defaultBranch main

    Write-Host "[OK] Git configured" -ForegroundColor Green
}
else {
    Write-Host "[OK] Git already configured" -ForegroundColor Green
}

# ------------------------------------
# Done
# ------------------------------------

Show-Done "Aviel's Dots are ready."
Write-Host "$ColorBlue         Restart Windows Terminal and PowerShell.$ColorReset"
Write-Host ""
