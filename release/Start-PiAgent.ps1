param(
    [string]$AppRoot = (Join-Path $env:ProgramFiles 'Microsoft VS Code Insiders\29995c8b2d\resources\app'),
    [string]$PiCli,
    [string]$SessionDirectory = (Join-Path $env:LOCALAPPDATA 'PiAgent\sessions'),
    [string]$Workspace
)
$ErrorActionPreference = 'Stop'
$AppRoot = (Resolve-Path -LiteralPath $AppRoot).Path
$installRoot = Split-Path (Split-Path (Split-Path $AppRoot -Parent) -Parent) -Parent
if (Get-Process -Name 'Code - Insiders' -ErrorAction SilentlyContinue | Where-Object { -not $_.Path -or $_.Path.StartsWith($installRoot + '\', [StringComparison]::OrdinalIgnoreCase) }) { throw 'Close the target VS Code Insiders processes first so the new environment is inherited.' }
$product = Get-Content -LiteralPath (Join-Path $AppRoot 'product.json') -Raw | ConvertFrom-Json
if ($product.commit -ne '29995c8b2db54a35ddb7b6c1fef20e4238828481') { throw 'Unsupported VS Code commit.' }
if (-not $PiCli) { $PiCli = (Get-Command pi.exe -CommandType Application -ErrorAction Stop).Source }
$PiCli = (Resolve-Path -LiteralPath $PiCli).Path
$extension = Join-Path $AppRoot 'out/vs/platform/agentHost/node/piEditHandshake.mjs'
if (-not (Test-Path -LiteralPath $extension)) { throw 'Install the Pi Agent files first.' }
$exe = Join-Path $installRoot 'Code - Insiders.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "Executable not found: $exe" }
New-Item -ItemType Directory -Force -Path $SessionDirectory | Out-Null
$env:VSCODE_PI_CLI = $PiCli
$env:VSCODE_PI_EXTENSION = $extension
$env:VSCODE_PI_SESSIONS = (Resolve-Path -LiteralPath $SessionDirectory).Path
if ($Workspace) { Start-Process -FilePath $exe -ArgumentList @('--new-window', ('"' + (Resolve-Path -LiteralPath $Workspace).Path + '"')) }
else { Start-Process -FilePath $exe -ArgumentList '--new-window' }
