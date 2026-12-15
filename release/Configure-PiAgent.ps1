param(
    [string]$PiCli,
    [string]$SessionDirectory = (Join-Path $env:LOCALAPPDATA 'PiAgent\sessions'),
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
if (-not $PiCli) { $PiCli = 'pi' }
if ($PiCli -in @('pi','pi.exe','pi.cmd','pi.ps1','pi.bat')) {
    $PiCli = (Get-Command $PiCli -CommandType Application,ExternalScript -ErrorAction Stop | Select-Object -First 1).Source
}
$PiCli = (Resolve-Path -LiteralPath $PiCli).Path
if ($PiCli -notmatch '^[a-z]:[\\/]' -or -not (Test-Path -LiteralPath $PiCli -PathType Leaf)) { throw 'Expected a local Pi CLI file.' }
$bin = Split-Path -Parent $PiCli
$entryPoint = $null
if ($PiCli -match '\.(cmd|bat|ps1)$') {
    # Resolve npm wrappers as data. Never evaluate shell text in the installer.
    $shim = [IO.File]::ReadAllText($PiCli)
    $pattern = '(?i)(?:%dp0%|%~dp0|\$\{?basedir\}?|\$PSScriptRoot)[\\/]*([^"''\r\n]+?\.(?:[cm]?js|exe))(?=["''\s]|$)'
    $targets = @([regex]::Matches($shim, $pattern) |
        ForEach-Object { [IO.Path]::GetFullPath((Join-Path $bin $_.Groups[1].Value)) } |
        Where-Object { (Split-Path -Leaf $_) -ne 'node.exe' -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Sort-Object -Unique)
    if ($shim -match '(?im)^\s*\$launcher\s*=\s*Join-Path\s+\$(?:basedir|PSScriptRoot)\s+["'']pi-launcher\.js["'']\s*$' -and $shim -match '(?i)&\s+node\s+\$launcher\b') {
        $launcher = Join-Path $bin 'pi-launcher.js'
        if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) { throw "Missing Pi launcher: $launcher" }
        $targets = @($launcher)
    }
    if (!$targets.Count) {
        # npm global, local .bin and pnpm global installations can use different shim templates.
        $roots = @(Join-Path $bin 'node_modules')
        if ((Split-Path -Leaf $bin) -eq '.bin') { $roots += Split-Path -Parent $bin }
        foreach ($root in $roots) {
            $targets = @(foreach ($name in '@earendil-works\pi-coding-agent','@mariozechner\pi-coding-agent') {
                foreach ($pkg in Get-Item -Path (Join-Path $root "$name\package.json") -ErrorAction SilentlyContinue) {
                    $meta = Get-Content -LiteralPath $pkg.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                    if ($meta.name -ne $name.Replace('\','/')) { continue }
                    $rel = if ($meta.bin -is [string]) { $meta.bin } else { $meta.bin.pi }
                    if ($rel -notmatch '\.(?:[cm]?js|exe)$') { continue }
                    $path = [IO.Path]::GetFullPath((Join-Path $pkg.DirectoryName $rel))
                    if ($path.StartsWith($pkg.DirectoryName + '\', [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $path -PathType Leaf)) { $path }
                }
            })
            if ($targets.Count) { break }
        }
    }
    if ($targets.Count -ne 1) { throw "Found $($targets.Count) Pi targets for $PiCli. Specify -PiCli with the CLI file path" }
    $PiCli = $targets[0]
}
if ($PiCli -match '\.[cm]?js$') {
    $entryPoint = $PiCli
    $PiCli = Join-Path $bin 'node.exe'
    if (-not (Test-Path -LiteralPath $PiCli -PathType Leaf)) {
        $PiCli = (Get-Command node.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    }
}
if ($PiCli -notmatch '^[a-z]:[\\/].*\.exe$') { throw 'Unsupported Pi command type.' }
$SessionDirectory = [IO.Path]::GetFullPath($SessionDirectory)
if ($SessionDirectory -notmatch '^[a-zA-Z]:[\\/]') { throw 'SessionDirectory must be on a local drive.' }
$configDirectory = Join-Path $env:LOCALAPPDATA 'PiAgent'
$configPath = Join-Path $configDirectory 'config.json'
if ((Test-Path -LiteralPath $configPath) -and -not $Force) { throw "Configuration already exists at $configPath. Use -Force to replace it." }
New-Item -ItemType Directory -Force -Path $configDirectory, $SessionDirectory | Out-Null
$settings = @{ version = 1; enabled = $true; executable = $PiCli; sessionDirectory = $SessionDirectory }
if ($entryPoint) { $settings.entryPoint = $entryPoint }
$config = $settings | ConvertTo-Json
$temporary = Join-Path $configDirectory ([guid]::NewGuid().ToString() + '.tmp')
$backup = Join-Path $configDirectory ([guid]::NewGuid().ToString() + '.bak')
$replaced = $false
try {
    [IO.File]::WriteAllText($temporary, $config, (New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $configPath) { [IO.File]::Replace($temporary, $configPath, $backup); $replaced = $true }
    else { [IO.File]::Move($temporary, $configPath) }
} finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
    if ($replaced -and (Test-Path -LiteralPath $backup)) { Remove-Item -LiteralPath $backup }
}
Write-Output "Pi Agent configured for this Windows user: $configPath. Restart VS Code normally."
