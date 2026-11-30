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

# Built-in "Aviel's Dots" logo, used when figlet is not installed yet
$AvielsDotsLogo = @(
    '    _        _      _ _       ____        _       '
    '   / \__   _(_) ___| ( )___  |  _ \  ___ | |_ ___ '
    '  / _ \ \ / / |/ _ \ |// __| | | | |/ _ \| __/ __|'
    ' / ___ \ V /| |  __/ | \__ \ | |_| | (_) | |_\__ \'
    '/_/   \_\_/ |_|\___|_| |___/ |____/ \___/ \__|___/'
)

# Big banner: the title in big letters, a subtitle and "by ...".
#   Show-Banner "Aviel's Dots" "Windows dotfiles bootstrap"
#
# The title is piped into figlet. On a clean computer figlet is not
# installed yet (the installer adds it), so then:
#   - "Aviel's Dots" uses the built-in logo above
#   - any other title is shown as plain text
function Show-Banner {
    param(
        [string]$Title,
        [string]$Subtitle
    )

    $By = "by $AuthorName"

    Clear-Host
    Write-Host ""

    # Turn the title into big letters
    if (Get-Command figlet -ErrorAction SilentlyContinue) {
        $Art = $Title | figlet
    }
    elseif ($Title -eq "Aviel's Dots") {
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

function Invoke-WithSpinner {
    param(
        [Parameter(Mandatory)][string]$Message,
        [Parameter(Mandatory)][scriptblock]$Action,
        [object[]]$ArgumentList
    )

    # Spinner frames, written as character codes (U+280B and so on), so
    # Windows PowerShell 5.1 can read this file even without a UTF-8 BOM
    $Frames = 0x280B, 0x2819, 0x2839, 0x2838, 0x283C, 0x2834, 0x2826, 0x2827, 0x2807, 0x280F |
        ForEach-Object { [string][char]$_ }

    # Run the work in the background so we can animate while it executes
    $Job = Start-Job -ScriptBlock $Action -ArgumentList $ArgumentList
    $Index = 0

    while ($Job.State -eq 'Running') {
        $Frame = $Frames[$Index % $Frames.Length]
        # \r rewrites the same line each tick to animate in place
        Write-Host -NoNewline "`r$ColorPeach$Frame$ColorReset $Message"
        Start-Sleep -Milliseconds 100
        $Index++
    }

    $Ok = $Job.State -eq 'Completed'
    Remove-Job $Job -Force

    # Check mark (U+2713) and cross (U+2717), as character codes for the same reason
    if ($Ok) {
        Write-Host "`r$ColorGreen$([char]0x2713)$ColorReset $Message"
    }
    else {
        Write-Host "`r$ColorPeach$([char]0x2717)$ColorReset $Message"
    }
}

function Show-Done {
    param([string]$Message)

    Write-Host ""
    Write-Host "$ColorPeach--------------------------------------------------$ColorReset"
    Write-Host ""
    Write-Host "$ColorGreen[DONE]$ColorReset $Message"
    Write-Host ""
}
