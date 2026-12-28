# start-apps

Windows-only launcher that starts a chosen set of apps. The apps live in
[`apps.json`](./apps.json); the script is [`start-apps.ps1`](./start-apps.ps1).

```powershell
start-apps
```

Or without the profile command:

```powershell
.\windows\scripts\start-apps\start-apps.ps1
```

## Profiles

| Choice | Profile | Apps |
| --- | --- | --- |
| 1 | Basic | Discord (Legcord, or Vesktop) |
| 2 | Semi-Code | VS Code, GitKraken |
| 3 | Fully-Code | VS Code, GitKraken, WebStorm, Azure VPN, Postman, Rider |

`AlwaysApps` start for every profile: Firefox, Teams, Outlook, KeePassXC,
Obsidian, and GitHub Copilot. Missing apps are skipped with a warning. Press
Enter to close the window when it's done.

## Start at sign-in

Answer `y` to the start-apps login question in `bootstrap/install.ps1`. This adds
`Start-apps.lnk` to:

```text
%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup
```

Delete that shortcut to turn it off.

## Add an app

Add a name and `.exe` path to one of `AlwaysApps`, `BasicApps`,
`SemiCodeApps`, or `FullyCodeApps`. Use `\\` for backslashes. Give a list to
try fallbacks in order:

```json
"BasicApps": {
  "Example App": [
    "%LOCALAPPDATA%\\Programs\\Example App\\Example.exe",
    "%ProgramFiles%\\Example App\\Example.exe"
  ]
}
```

- `%LOCALAPPDATA%` and similar variables are expanded.
- `*` matches version folders, e.g. `WebStorm*`. If several match, the script
  uses the last result returned, which is not necessarily the newest version.

## JetBrains app locations

WebStorm and Rider may be installed in different locations. The script checks
these folders in order and starts the first match:

1. `%ProgramFiles%\JetBrains`
2. `%LOCALAPPDATA%\Programs`

If neither matches, add the app's path to `apps.json`. For Toolbox
installations, find the path in the app's settings. See the
[WebStorm installation guide](https://www.jetbrains.com/help/webstorm/installation-guide.html).
