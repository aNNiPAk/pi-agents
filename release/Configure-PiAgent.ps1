param(
    [string]$PiCli,
    [string]$SessionDirectory = (Join-Path $env:LOCALAPPDATA 'PiAgent\sessions'),
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
if (-not $PiCli) { $PiCli = (Get-Command pi.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source }
$PiCli = (Resolve-Path -LiteralPath $PiCli).Path
if ($PiCli -notmatch '^[a-zA-Z]:[\\/].*\.exe$' -or -not (Test-Path -LiteralPath $PiCli -PathType Leaf)) { throw 'PiCli must point to a local pi.exe.' }
$SessionDirectory = [IO.Path]::GetFullPath($SessionDirectory)
if ($SessionDirectory -notmatch '^[a-zA-Z]:[\\/]') { throw 'SessionDirectory must be on a local drive.' }
$configDirectory = Join-Path $env:LOCALAPPDATA 'PiAgent'
$configPath = Join-Path $configDirectory 'config.json'
if ((Test-Path -LiteralPath $configPath) -and -not $Force) { throw "Configuration already exists at $configPath. Use -Force to replace it." }
New-Item -ItemType Directory -Force -Path $configDirectory, $SessionDirectory | Out-Null
$config = @{ version = 1; enabled = $true; executable = $PiCli; sessionDirectory = $SessionDirectory } | ConvertTo-Json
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
