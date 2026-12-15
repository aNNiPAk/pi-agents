# Pi Agent for VS Code

Experimental native Pi integration for the VS Code side chat. Pi runs as an independent RPC process. The VS Code Agent Host handles chat, model selection, permissions and file review.

## Source layout

`editor/` is a Git submodule of the [VS Code fork](https://github.com/aNNiPAk/vscode-local-acp-core/tree/pi/1.151-29995c8b2d). The Pi changes live as commits on the dedicated `pi/1.151-29995c8b2d` branch. The Local ACP branch is maintained separately.

The upstream base is `29995c8b2db54a35ddb7b6c1fef20e4238828481` (Insiders 1.151.0). The parent repository pins the exact editor commit through the Git submodule entry. `pi-native-management.patch` is the exported diff against that upstream base, retained for users who prefer applying a patch to their own checkout. CI checks that applying it produces exactly the same Git tree as the pinned editor.

## Clone and verify

```powershell
git clone --recurse-submodules https://github.com/aNNiPAk/pi-agents.git
cd pi-agents
node scripts/check-editor.mjs
```

For an existing checkout, run `git submodule update --init --recursive`. The check may fetch the upstream base commit into a shallow submodule to compare trees.

## Build on Windows

Use x64 Node.js 24.22.3 or newer 24.x, pnpm 12.26.0, Python and the Windows native build prerequisites described in the [VS Code build guide](https://github.com/microsoft/vscode/wiki/How-to-Contribute). Use a short checkout path to reduce Windows path-length problems.

```powershell
pwsh -NoProfile -File ./scripts/build-editor-windows.ps1 -PrepareOnly
pwsh -NoProfile -File ./scripts/build-editor-windows.ps1
```

The build installs dependencies with the frozen lockfile and runs the upstream `vscode-win32-x64` packaging task. It stops if `VSCode-win32-x64` already exists. The script does not modify the installed Insiders application.

Install Pi separately. Configure it once for your Windows user, then open the built editor normally.

```powershell
./release/Configure-PiAgent.ps1
$editorName = (Get-Content -Raw ./editor/product.json | ConvertFrom-Json).nameShort + '.exe'
& (Join-Path ./VSCode-win32-x64 $editorName) D:/your-project
```

The configuration is stored in `%LOCALAPPDATA%\PiAgent\config.json`. Pass `-PiCli 'C:\path\to\pi.exe'` if Pi is not on PATH. The Agent Host locates the Pi module within the editor automatically. The three `VSCODE_PI_CLI`, `VSCODE_PI_EXTENSION` and `VSCODE_PI_SESSIONS` variables remain available as an explicit legacy override. Check the executable name in the build output if your product configuration differs. Keep Pi credentials outside the repository.

## Installed Insiders

The [release page](https://github.com/aNNiPAk/pi-agents/releases) contains experimental Windows replacement files for the exact Insiders commit. See the [installation guide](release/README.md) for hash checks, backups and restoration. Source builds and installed-Insiders replacement packages are separate workflows.

## Maintain the patch

Make and commit VS Code changes in `editor/` on the Pi branch. Push the editor commit to the fork before updating the parent repository. Ensure the upstream base is available in the submodule, then run

```powershell
git -C editor fetch --depth 1 origin 29995c8b2db54a35ddb7b6c1fef20e4238828481
node scripts/export-editor-patch.mjs
git add editor pi-native-management.patch
node scripts/check-editor.mjs
```

Commit the parent gitlink and exported patch together. For a new VS Code base, update the base SHA in both scripts and port the Pi commits to a new branch before exporting.

## Features and limits

- Native chat selection and per-chat model and reasoning settings.
- Workspace Trust, tool selection and file approval integration.
- FileEditTracker integration for Working Set and Keep/Undo.
- One local workspace folder per chat.

The implementation remains experimental. Reports and scripts such as `picker-check.mjs` and `permissions-local.mjs` document earlier validation. Live model checks can consume provider quota. GUI review and restart behavior need verification for each new VS Code revision.

## License

VS Code source retains its upstream MIT license in the submodule. Pi and other dependencies retain their respective licenses.

## Windows CLI discovery

The installer resolves pi on PATH. Native executables run directly. For standard npm pi.cmd and pi.ps1 wrappers, setup resolves the JavaScript entry point and uses node.exe for both model discovery and chat. Custom shell wrappers and aliases require an explicit path to the executable or JS file. To switch installations, run Configure-PiAgent.ps1 -Force from the extracted release, then restart Insiders. Existing configurations are preserved on upgrade.
