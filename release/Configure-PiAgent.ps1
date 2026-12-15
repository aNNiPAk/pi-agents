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
    $targets = @([regex]::Matches($shim, '(?i)(?:%dp0%|%~dp0|\$basedir)[\\/]+([^"\r\n]+?\.[cm]?js)"') |
        ForEach-Object { [IO.Path]::GetFullPath((Join-Path $bin $_.Groups[1].Value)) } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -Unique)
    if ($targets.Count -ne 1) { throw 'Unknown Pi wrapper. Supply -PiCli with the actual CLI .js, .mjs, .cjs or .exe path.' }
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
