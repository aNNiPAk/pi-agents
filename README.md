# Pi Agent for VS Code Agent Host

Experimental native Pi integration for the VS Code side chat. The consolidated patch connects Pi RPC to the local Agent Host, adds model and reasoning selection per chat, exposes file tools, and integrates workspace trust and file approvals.

For Windows Insiders 1.151.0, the release ZIP contains built replacement files and install, launch and restore scripts. See [the installation guide](release/README.md) for the exact commit, hash checks and verification limitations. The source patch remains available for development builds.

## Apply

Base revision `29995c8b2db54a35ddb7b6c1fef20e4238828481`. Ported from the Pi prototype at `e04a5b47`.

```powershell
git checkout 29995c8b2db54a35ddb7b6c1fef20e4238828481
git apply D:/path/to/pi-agents/pi-native-management.patch
```

Follow the [VS Code build instructions](https://github.com/microsoft/vscode/wiki/How-to-Contribute). Before launching the development build, set:

```powershell
$env:VSCODE_DEV = '1'
$env:VSCODE_PI_CLI = (Get-Command pi.exe -CommandType Application).Source
$env:VSCODE_PI_EXTENSION = 'D:/vscode/src/vs/platform/agentHost/node/piEditHandshake.mjs'
$env:VSCODE_PI_SESSIONS = 'D:/pi-sessions'
# Optional additional folder restriction
$env:VSCODE_PI_WORKSPACE = 'D:/your/project'
```

## Prepare a checkout matching installed Insiders

The installed Insiders version used for this port was `1.151.0-insider`, commit `29995c8b2db54a35ddb7b6c1fef20e4238828481`. The consolidated patch was checked against that clean source revision.

Run the preparation script to fetch the revision and apply the patch into a new directory.

```powershell
./scripts/prepare-insiders.ps1 -Destination D:/src/vscode-pi
```

The script compares the installed Insiders commit with the supported revision. If your installation has updated, the script reports the new commit and stops before creating the checkout. Use `-Source` to fetch from an existing local VS Code repository.

The resulting checkout still requires a VS Code development build. Pi registration currently requires `VSCODE_DEV=1`. The installed Insiders binaries are not modified by the script.

Install and authenticate Pi separately. Keep credentials outside this repository.

## Features

- Native chat selection, per-chat model and reasoning settings.
- Ask limits Pi to enabled read tools. Agent uses the selected tools.
- Workspace Trust and native Agent Host permission requests.
- FileEditTracker integration for Working Set and Keep/Undo.
- One local workspace folder per chat.

## Verification

Run the scripts from a built VS Code checkout, with this repository placed alongside it. They expect the checkout's compiled output and source paths.

```powershell
node ../pi-agents/picker-check.mjs (Get-Command pi.exe).Source
node ../pi-agents/permissions-local.mjs (Get-Command pi.exe).Source
```

The picker test sends requests to OpenCode Go and consumes quota. The permission test uses a local fixture server and an isolated Pi state directory. See the accompanying Markdown reports for GUI evidence and limitations. Manual denial through the UI and restoration after a full editor restart remain unverified.

## License

The patch targets Microsoft VS Code, distributed under its upstream MIT license. Pi and other dependencies retain their respective licenses. The repository excludes the VS Code checkout and Pi executable.

