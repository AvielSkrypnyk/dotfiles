# Made by Aviel Skrypnyk
# Repository:
# https://github.com/AvielSkrypnyk/dotfiles

param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$CliArgs
)

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$binaryPath = Join-Path $scriptRoot "dist\win-x64\bunq.exe"
$projectPath = Join-Path $scriptRoot "bunq-suite\Bunq.Cli\Bunq.Cli.csproj"

# Shared banner helpers (the repo folder is three folders up)
. (Join-Path $scriptRoot "..\..\..\bootstrap\lib\helpers.ps1")

# No arguments opens the menu, so show the banner first.
# Commands like "bunq login" stay quiet, so they work in other scripts.
if (-not $CliArgs) {
    Show-Banner
}

if (Test-Path $binaryPath) {
    & $binaryPath @CliArgs
    exit $LASTEXITCODE
}

dotnet run --project $projectPath -- @CliArgs
exit $LASTEXITCODE
