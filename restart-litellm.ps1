param(
    [string]$Config = ""
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

if ($Config) {
    $Config = (Resolve-Path -LiteralPath $Config -ErrorAction Stop).Path
}

Get-NetTCPConnection -LocalPort 4000 -State Listen -ErrorAction SilentlyContinue |
    ForEach-Object {
        $proc = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
        if ($proc -and $proc.ProcessName -match '^(litellm|python|pythonw)(\.exe)?$') {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
        } elseif ($proc) {
            Write-Warning "Port 4000 is held by $($proc.ProcessName) (PID $($proc.Id)); not stopping it."
        }
    }
Start-Sleep -Seconds 2

$startScript = Join-Path $root 'start-litellm.ps1'
$startArgs = @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden',
    '-File', "`"$startScript`""
)
if ($Config) {
    $startArgs += @('-Config', "`"$Config`"")
}

Start-Process -FilePath "powershell.exe" `
    -ArgumentList $startArgs `
    -WindowStyle Hidden

for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Seconds 1
    try {
        $r = Invoke-RestMethod -Uri "http://127.0.0.1:4000/health/liveliness" -TimeoutSec 2
        Write-Host "LiteLLM OK: $r"
        exit 0
    } catch {}
}

throw "LiteLLM did not start within 40 seconds. See $root\litellm.log"
