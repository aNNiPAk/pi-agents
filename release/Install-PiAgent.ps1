param(
    [string]$AppRoot = (Join-Path $env:ProgramFiles 'Microsoft VS Code Insiders\29995c8b2d\resources\app'),
    [string]$PiCli,
    [switch]$Restore
)
$ErrorActionPreference = 'Stop'
$commit = '29995c8b2db54a35ddb7b6c1fef20e4238828481'
$allowed = @(
    'out/vs/platform/agentHost/node/agentHostMain.js',
    'out/vs/workbench/workbench.desktop.main.js',
    'out/vs/sessions/sessions.desktop.main.js',
    'out/vs/platform/agentHost/node/piEditHandshake.mjs',
    'out/vs/platform/agentHost/node/piHostToolsExtension.mjs'
)
function Get-FileHashOrNull([string]$Path) {
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $sha = [Security.Cryptography.SHA256]::Create()
        $stream = [IO.File]::OpenRead($Path)
        try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '').ToLowerInvariant() }
        finally { $stream.Dispose(); $sha.Dispose() }
    }
    return $null
}
$AppRoot = (Resolve-Path -LiteralPath $AppRoot).Path
$installRoot = Split-Path (Split-Path (Split-Path $AppRoot -Parent) -Parent) -Parent
if (Get-Process -Name 'Code - Insiders' -ErrorAction SilentlyContinue | Where-Object { -not $_.Path -or $_.Path.StartsWith($installRoot + '\', [StringComparison]::OrdinalIgnoreCase) }) {
    throw 'Close the target VS Code Insiders installation before installing or restoring.'
}
$product = Get-Content -LiteralPath (Join-Path $AppRoot 'product.json') -Raw | ConvertFrom-Json
if ($product.commit -ne $commit) { throw "Unsupported VS Code commit: $($product.commit). Expected $commit." }
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw | ConvertFrom-Json
if ($manifest.commit -ne $commit -or @($manifest.files).Count -ne $allowed.Count) { throw 'Invalid release manifest.' }
$seen = @{}
$plan = @()
foreach ($file in $manifest.files) {
    if ($allowed -cnotcontains $file.path -or $seen.ContainsKey($file.path)) { throw "Unexpected manifest path: $($file.path)" }
    $seen[$file.path] = $true
    $target = Join-Path $AppRoot $file.path
    $source = Join-Path $PSScriptRoot $file.path
    $backup = "$target.pi-agent-$($commit.Substring(0,10)).bak"
    if ((Get-FileHashOrNull $source) -ne $file.patched) { throw "Release file failed verification: $source" }
    $current = Get-FileHashOrNull $target
    $saved = Get-FileHashOrNull $backup
    if ($Restore) {
        if ($current -ne $file.patched) { throw "Cannot restore modified or missing file: $target" }
        if ($null -ne $file.original -and $saved -ne $file.original) { throw "Original backup missing or invalid: $backup" }
    } else {
        if ($current -ne $file.original -and $current -ne $file.patched -and (-not $file.previous -or $current -ne $file.previous)) { throw "Installed file differs from expected original or supported previous release: $target" }
        if ($null -ne $saved -and $saved -ne $file.original) { throw "Conflicting backup: $backup" }
        if ($current -ne $file.original -and $null -ne $file.original -and $saved -ne $file.original) { throw "Patched file has no valid original backup: $target" }
    }
    $plan += [pscustomobject]@{ File=$file; Target=$target; Source=$source; Backup=$backup; Current=$current }
}
if (-not $Restore) {
    # Save every original before changing any installed file.
    foreach ($item in $plan) {
        if ($null -ne $item.File.original -and $item.Current -eq $item.File.original -and -not (Test-Path -LiteralPath $item.Backup)) {
            Copy-Item -LiteralPath $item.Target -Destination $item.Backup
        }
    }
    $rollbackDirectory = Join-Path ([IO.Path]::GetTempPath()) ('pi-agent-install-' + [guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $rollbackDirectory | Out-Null
    $snapshots = @()
    $writing = $false
    $keepRollback = $false
    try {
        $index = 0
        foreach ($item in $plan) {
            if ($item.Current -eq $item.File.patched) { continue }
            $snapshot = Join-Path $rollbackDirectory ([string]$index++)
            $snapshots += [pscustomobject]@{ Item=$item; Path=$snapshot }
            if ($null -ne $item.Current) { Copy-Item -LiteralPath $item.Target -Destination $snapshot }
        }
        $writing = $true
        foreach ($item in $plan) {
            if ($item.Current -ne $item.File.patched) { Copy-Item -LiteralPath $item.Source -Destination $item.Target -Force }
        }
        foreach ($item in $plan) { if ((Get-FileHashOrNull $item.Target) -ne $item.File.patched) { throw "Verification failed: $($item.Target)" } }
    } catch {
        $failure = $_
        foreach ($entry in $snapshots) {
            if (-not $writing) { break }
            $item = $entry.Item
            try {
                if ($null -ne $item.Current -and (Test-Path -LiteralPath $entry.Path)) { Copy-Item -LiteralPath $entry.Path -Destination $item.Target -Force }
                elseif ($null -eq $item.Current -and (Test-Path -LiteralPath $item.Target)) { Remove-Item -LiteralPath $item.Target }
            } catch { $keepRollback = $true; Write-Warning "Rollback failed for $($item.Target): $_. Snapshots retained at $rollbackDirectory" }
        }
        throw $failure
    } finally {
        if (-not $keepRollback) {
            foreach ($entry in $snapshots) { if (Test-Path -LiteralPath $entry.Path) { Remove-Item -LiteralPath $entry.Path } }
            if (Test-Path -LiteralPath $rollbackDirectory) { Remove-Item -LiteralPath $rollbackDirectory }
        }
    }
    Write-Output 'Pi Agent files installed.'
    $configPath = Join-Path $env:LOCALAPPDATA 'PiAgent\config.json'
    if (Test-Path -LiteralPath $configPath) {
        Write-Output "Existing Pi configuration retained: $configPath"
        if ($PiCli) { Write-Warning 'Use Configure-PiAgent.ps1 -PiCli <path> -Force to replace the existing configuration.' }
    } else {
        try { & (Join-Path $PSScriptRoot 'Configure-PiAgent.ps1') -PiCli $PiCli }
        catch { Write-Warning "Files are installed, but Pi was not configured: $_. Run Configure-PiAgent.ps1 as your normal Windows user." }
    }
    Write-Output 'Start VS Code normally after Pi is configured.'
} else {
    foreach ($item in $plan) {
        if ($null -eq $item.File.original) { Remove-Item -LiteralPath $item.Target }
        else { Copy-Item -LiteralPath $item.Backup -Destination $item.Target -Force }
    }
    Write-Output 'Original files restored. Backup files were retained.'
}
