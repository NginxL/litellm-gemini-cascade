$ErrorActionPreference = "Stop"
$env:PYTHONIOENCODING = "utf-8"
$env:PYTHONUTF8 = "1"
$env:LITELLM_LOCAL_MODEL_COST_MAP = "True"
$root = $PSScriptRoot
$envFile = Join-Path $root ".env"
$configFile = Join-Path $root "config.yaml"
$litellm = Join-Path $root ".venv\Scripts\litellm.exe"

if (-not (Test-Path $litellm)) {
    throw "LiteLLM not installed: $litellm"
}

if (Test-Path $envFile) {
    Get-Content -LiteralPath $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            $idx = $line.IndexOf("=")
            $name = $line.Substring(0, $idx).Trim()
            $value = $line.Substring($idx + 1).Trim()
            [Environment]::SetEnvironmentVariable($name, $value, "Process")
        }
    }
}

$logFile = Join-Path $root "litellm.log"
if (Test-Path $logFile) {
    $size = (Get-Item $logFile).Length
    if ($size -gt 5MB) {
        $prevLog = Join-Path $root "litellm.log.prev"
        Move-Item -LiteralPath $logFile -Destination $prevLog -Force
    }
}

Write-Host "LiteLLM: http://127.0.0.1:4000/v1 (model: gemini-free-cascade)"
& cmd.exe /c "`"$litellm`" --config `"$configFile`" --host 127.0.0.1 --port 4000 >> `"$logFile`" 2>&1"
