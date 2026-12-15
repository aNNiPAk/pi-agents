[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Destination,
    [string]$CodeCommand = 'code-insiders.cmd',
    [string]$Source = 'https://github.com/microsoft/vscode.git'
)
$ErrorActionPreference = 'Stop'
$revision = '29995c8b2db54a35ddb7b6c1fef20e4238828481'
$patch = Join-Path $PSScriptRoot '../pi-native-management.patch'
$version = @(& $CodeCommand --version)
if ($LASTEXITCODE -ne 0 -or $version.Count -lt 2) { throw 'Cannot determine VS Code Insiders version.' }
if ($version[1].Trim() -ne $revision) {
    throw "Installed Insiders commit $($version[1]) differs from supported commit $revision. Update the patch for this revision first."
}
if (Test-Path -LiteralPath $Destination) { throw 'Destination already exists. Choose a new directory.' }
New-Item -ItemType Directory -Path $Destination | Out-Null
& git -C $Destination init
if ($LASTEXITCODE -ne 0) { throw 'git init failed.' }
& git -C $Destination fetch --depth=1 $Source $revision
if ($LASTEXITCODE -ne 0) { throw 'Fetching the VS Code revision failed.' }
& git -C $Destination checkout --detach FETCH_HEAD
if ($LASTEXITCODE -ne 0) { throw 'Checking out VS Code failed.' }
& git -C $Destination apply --check $patch
if ($LASTEXITCODE -ne 0) { throw 'Patch does not apply to the selected revision.' }
& git -C $Destination apply $patch
if ($LASTEXITCODE -ne 0) { throw 'Applying the patch failed.' }
Write-Output "Pi Agent patch applied to $Destination. Follow the VS Code build instructions."

