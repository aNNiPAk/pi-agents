#requires -Version 7.0
[CmdletBinding()]
param([switch]$PrepareOnly)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'This script builds Windows x64 VS Code.' }
$root = Split-Path -Parent $PSScriptRoot
$editor = Join-Path $root 'editor'
& node (Join-Path $PSScriptRoot 'check-editor.mjs')
if ($LASTEXITCODE -ne 0) { throw 'Pinned editor validation failed. Initialize the submodule first.' }
if ($PrepareOnly) { return }
$destination = Join-Path $root 'VSCode-win32-x64'
if (Test-Path -LiteralPath $destination) { throw "Move the existing build at $destination before building." }
Push-Location -LiteralPath $editor
try {
    $required = [version](Get-Content -Raw .nvmrc).Trim()
    $actual = [version](& node -p 'process.versions.node')
    if ($LASTEXITCODE -ne 0 -or $actual.Major -ne $required.Major -or $actual -lt $required) { throw "Use Node $required or newer within major $($required.Major)." }
    if ((& node -p 'process.arch') -ne 'x64') { throw 'Use x64 Node.js.' }
    $manager = (Get-Content -Raw package.json | ConvertFrom-Json).packageManager -replace '^pnpm@', ''
    if ((& pnpm --version) -ne $manager -or $LASTEXITCODE -ne 0) { throw "Use pnpm $manager." }
    & pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    & pnpm run gulp vscode-win32-x64
    if ($LASTEXITCODE -ne 0) { throw 'VS Code packaging failed.' }
    Write-Output "Built editor: $destination"
} finally { Pop-Location }
