# Pi Agent replacement files for VS Code Insiders 1.151.0

Experimental Windows x64 package for VS Code Insiders commit `29995c8b2db54a35ddb7b6c1fef20e4238828481`. The ZIP contains replacement files under `out/`, two Pi modules, a SHA-256 manifest and PowerShell scripts. It does not contain VS Code or Pi. Install the Pi CLI separately and configure its models as usual.

Close all windows of the target Insiders installation. Extract the whole ZIP to a writable folder. Open PowerShell in that folder, then run the following command from an elevated shell if VS Code is installed under Program Files.

```powershell
.\Install-PiAgent.ps1
```

The installer checks the VS Code commit and original file hashes before changing anything. It saves originals alongside them with a `.pi-agent-29995c8b2d.bak` suffix. If the hashes differ, stop and use a package built for that installation. Do not bypass the checks.

Close the target Insiders installation before starting it with Pi enabled.

```powershell
.\Start-PiAgent.ps1 -Workspace 'D:\your-project'
```

The launcher finds `pi.exe` on PATH. Use `-PiCli 'C:\path\to\pi.exe'` if needed. Pi sessions default to `%LOCALAPPDATA%\PiAgent\sessions`. The environment variables apply to this launch. The Pi agent is registered when these variables are present. For a non-default installation use `-AppRoot 'C:\...\29995c8b2d\resources\app'` on both scripts.

To restore the originals, close Insiders and run the following command with the same permissions used for installation.

```powershell
.\Install-PiAgent.ps1 -Restore
```

Backups are retained after restoration. VS Code updates can replace the files and require a new package. Manual replacement is also possible by copying the contents of `out/` into the matching `resources/app/out/` directory, after saving and verifying the originals. The manifest paths are relative to `resources/app`.

## Verification and limitations

The VS Code production bundles were built from the pinned source with the Pi patch. The installer was tested against an isolated copy for install, repeated install and restore. An isolated editor window started, but Windows denied UI input during the graphical test. Pi selection, live RPC and native review have not been verified for this package. The editor log also showed Copilot startup during the isolated launch, so absence of Copilot Runtime has not been established. Treat this as a preview and keep the backups.

VS Code source license and third-party notices are included. The source patch is distributed separately with the release.
