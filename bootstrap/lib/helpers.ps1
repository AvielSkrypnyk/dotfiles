# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles

# ------------------------------------
# Shared bootstrap helpers
# Colors, banner and status output.
# Change branding/theme here once.
# ------------------------------------

# Catppuccin Macchiato palette
$ColorPeach = "$([char]27)[38;2;245;169;127m"
$ColorBlue  = "$([char]27)[38;2;138;173;244m"
$ColorGreen = "$([char]27)[38;2;166;218;149m"
$ColorText  = "$([char]27)[38;2;202;211;245m"
$ColorReset = "$([char]27)[0m"

$AuthorName = "Aviel Skrypnyk"
$ProjectName = "Aviel's Dots"

# Built-in "Aviel's Dots" logo, used when figlet is not installed yet
$AvielsDotsLogo = @(
    '    _        _      _ _       ____        _       '
    '   / \__   _(_) ___| ( )___  |  _ \  ___ | |_ ___ '
    '  / _ \ \ / / |/ _ \ |// __| | | | |/ _ \| __/ __|'
    ' / ___ \ V /| |  __/ | \__ \ | |_| | (_) | |_\__ \'
    '/_/   \_\_/ |_|\___|_| |___/ |____/ \___/ \__|___/'
)

# Turn a script path into a banner title.
#   Get-ScriptTitle "C:\dotfiles\windows\scripts\link-config.ps1"   ->   "Link Config"
function Get-ScriptTitle {
    param([string]$ScriptPath)

    # link-config.ps1  ->  link-config
    $Name = [IO.Path]::GetFileNameWithoutExtension($ScriptPath)

    # link-config  ->  link config
    $Name = $Name.Replace("-", " ")

    # link config  ->  Link Config
    return (Get-Culture).TextInfo.ToTitleCase($Name)
}

# Big banner: the title in big letters, a subtitle and "by ...".
#   Show-Banner                                               title from the script name, subtitle "Aviel's Dots"
#   Show-Banner "Aviel's Dots" "Windows dotfiles bootstrap"   to use own title and subtitle
#
# The title is piped into figlet. On a clean computer figlet is not
# installed yet (the installer adds it), so then:
#   - "Aviel's Dots" uses the built-in logo above
#   - any other title is shown as plain text
function Show-Banner {
    param(
        [string]$Title,
        [string]$Subtitle = $ProjectName
    )

    # No title given? Use the name of the script that called Show-Banner.
    if (-not $Title) {
        $Title = Get-ScriptTitle $MyInvocation.PSCommandPath
    }

    $By = "by $AuthorName"

    Clear-Host
    Write-Host ""

    # Turn the title into big letters
    if (Test-Command "figlet") {
        $Art = $Title | figlet
    }
    elseif ($Title -eq $ProjectName) {
        $Art = $AvielsDotsLogo
    }
    else {
        $Art = @($Title)
    }

    # Find the widest line, so the subtitle and divider line up under the title.
    # Never go below 50 so short titles still get a full-width banner.
    $Width = 50
    foreach ($Line in $Art) {
        if ($Line.Length -gt $Width) {
            $Width = $Line.Length
        }
    }

    foreach ($Line in $Art) {
        Write-Host "$ColorPeach$Line$ColorReset"
    }

    Write-Host ""

    # Center the two lines under the title
    $SubPad = [math]::Floor(($Width - $Subtitle.Length) / 2)
    $ByPad = [math]::Floor(($Width - $By.Length) / 2)
    Write-Host "$ColorBlue$(' ' * $SubPad)$Subtitle$ColorReset"
    Write-Host "$ColorText$(' ' * $ByPad)$By$ColorReset"

    Write-Host ""
    Write-Host "$ColorPeach$('-' * $Width)$ColorReset"
    Write-Host ""
}

function Show-Loading {
    param([string]$Message)

    Write-Host "$ColorPeach::$ColorReset $Message"
}

# Is this command installed?  Usage:  if (Test-Command "bat") { ... }
function Test-Command {
    param([string]$Name)

    $Command = Get-Command $Name -ErrorAction SilentlyContinue
    if ($Command) {
        return $true
    }
    return $false
}

# Returns the folder Scoop installed a package into, or nothing.
#   Get-ScoopPackagePath "btop"  ->  C:\Users\you\scoop\apps\btop\current
function Get-ScoopPackagePath {
    param([string]$Name)

    if (-not (Test-Command "scoop")) {
        return $null
    }

    # 2>$null hides errors and 6>$null hides Scoop's Write-Host messages
    $PackagePath = & scoop prefix $Name 2>$null 6>$null
    $ScoopWorked = $?

    if (-not $ScoopWorked) {
        return $null
    }
    if (-not $PackagePath) {
        return $null
    }
    if (-not (Test-Path -LiteralPath $PackagePath -PathType Container)) {
        return $null
    }
    return $PackagePath
}

# Run a script block in the background with an animated spinner.
#   Invoke-WithSpinner "Installing bat" { winget install sharkdp.bat }
#
# If the work fails, its errors are shown and the script stops.
function Invoke-WithSpinner {
    param(
        [Parameter(Mandatory)][string]$Message,
        [Parameter(Mandatory)][scriptblock]$Action,
        [object[]]$ArgumentList
    )

    # Spinner frames, written as character codes (U+280B and so on), so
    # Windows PowerShell 5.1 can read this file even without a UTF-8 BOM
    $FrameCodes = @(0x280B, 0x2819, 0x2839, 0x2838, 0x283C, 0x2834, 0x2826, 0x2827, 0x2807, 0x280F)
    $Frames = @()
    foreach ($Code in $FrameCodes) {
        $Frames += [string][char]$Code
    }

    # Run the work in the background so we can animate while it executes
    $Job = Start-Job -ScriptBlock $Action -ArgumentList $ArgumentList
    $FrameNumber = 0

    while ($Job.State -eq "Running") {
        $Frame = $Frames[$FrameNumber]
        # `r moves back to the start of the line, so each frame draws over the last
        Write-Host -NoNewline "`r$ColorPeach$Frame$ColorReset $Message"
        Start-Sleep -Milliseconds 100

        $FrameNumber++
        if ($FrameNumber -ge $Frames.Count) {
            $FrameNumber = 0
        }
    }

    # The work succeeded when the job completed without errors
    $Succeeded = $true
    if ($Job.State -ne "Completed") {
        $Succeeded = $false
    }
    if ($Job.ChildJobs[0].Error.Count -gt 0) {
        $Succeeded = $false
    }

    try {
        if (-not $Succeeded) {
            # Show the job's output and errors so you can see what went wrong
            Receive-Job $Job -ErrorAction Continue | Out-Host
        }
    }
    finally {
        Remove-Job $Job -Force
    }

    # Check mark (U+2713) and cross (U+2717), as character codes for the same reason
    if ($Succeeded) {
        Write-Host "`r$ColorGreen$([char]0x2713)$ColorReset $Message"
    }
    else {
        Write-Host "`r$ColorPeach$([char]0x2717)$ColorReset $Message"
        throw "$Message failed."
    }
}

function Show-Done {
    param([string]$Message)

    Write-Host ""
    Write-Host "$ColorPeach$('-' * 50)$ColorReset"
    Write-Host ""
    Write-Host "$ColorGreen[DONE]$ColorReset $Message"
    Write-Host ""
}
