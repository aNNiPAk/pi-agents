# Pi Agent for VS Code Insiders 1.151.0

Experimental Windows x64 replacement files for VS Code Insiders commit `29995c8b2db54a35ddb7b6c1fef20e4238828481`. Install Pi separately and configure its models as usual.

Close the target VS Code Insiders installation. Extract the entire ZIP to a writable folder. Open PowerShell as administrator under your usual Windows account for a system installation, then run

```powershell
.\Install-PiAgent.ps1
```

The installer checks the commit and file hashes, backs up originals beside the files and installs the patched bundles. It also recognizes the pi.1 and pi.2 packages. It finds the pi command on PATH and creates `%LOCALAPPDATA%\PiAgent\config.json` for the current Windows user. If Pi is elsewhere, pass `-PiCli 'C:\path\to\pi.exe'`. An existing Pi configuration is retained.

Open VS Code normally from Start, a project folder or a `.code-workspace` file. No launcher or environment variables are required. Fully close VS Code once after installation so the new files are loaded.

If the installer could not find Pi, or you ran it under a different administrator account, run this as your normal Windows user

```powershell
.\Configure-PiAgent.ps1 -PiCli 'C:\path\to\pi.exe'
```

To change an existing configuration, add `-Force`. Sessions default to `%LOCALAPPDATA%\PiAgent\sessions`. The configuration is read from the user profile and is independent of workspace settings. Set `enabled` to `false` in the JSON file to disable Pi, then restart VS Code.

To restore the original bundles, close Insiders and run with the same permissions used to install

```powershell
.\Install-PiAgent.ps1 -Restore
```

Backups and the per-user Pi configuration are retained. For a non-default installation pass `-AppRoot 'C:\...\29995c8b2d\resources\app'`. Updates to VS Code may replace the files and require a matching release.

## Verification and limitations

The production bundles were built from the pinned source. Installation, upgrade and restoration were tested on an isolated copy. An isolated editor started without `VSCODE_PI_*` variables and its log confirmed registration of the Pi provider. Live Pi interaction and review in this package remain unverified. Keep the backups. The package does not establish that Copilot Runtime never starts.

VS Code license and third-party notices are included. The source patch is distributed separately with the release.

## Windows CLI discovery

The installer resolves pi on PATH. Native executables run directly. For standard npm pi.cmd and pi.ps1 wrappers, setup resolves the JavaScript entry point and uses node.exe for both model discovery and chat. Custom shell wrappers and aliases require an explicit path to the executable or JS file. To switch installations, run Configure-PiAgent.ps1 -Force from the extracted release, then restart Insiders. Existing configurations are preserved on upgrade.
