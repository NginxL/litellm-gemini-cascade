param(
    [string]$Config = ""
)

$ErrorActionPreference = "Stop"
$env:PYTHONIOENCODING = "utf-8"
$env:PYTHONUTF8 = "1"
$env:LITELLM_LOCAL_MODEL_COST_MAP = "True"
$root = $PSScriptRoot
$envFile = Join-Path $root ".env"
$litellm = Join-Path $root ".venv\Scripts\litellm.exe"

if ($Config) {
    $configFile = (Resolve-Path -LiteralPath $Config -ErrorAction Stop).Path
} else {
    $generatedConfig = Join-Path $root "config.generated.yaml"
    $configFile = if (Test-Path -LiteralPath $generatedConfig) {
        $generatedConfig
    } else {
        Join-Path $root "config.yaml"
    }
}

if (-not (Test-Path $litellm)) {
    throw "LiteLLM not installed: $litellm"
}

if (-not (Test-Path -LiteralPath $configFile)) {
    throw "LiteLLM config not found: $configFile"
}

if (Test-Path $envFile) {
    Get-Content -LiteralPath $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            if ($line -match '^export\s+') {
                $line = $line -replace '^export\s+', ''
            }
            $idx = $line.IndexOf("=")
            $name = $line.Substring(0, $idx).Trim()
            $value = $line.Substring($idx + 1).Trim()
            if ($value.Length -ge 2 -and (
                ($value.StartsWith('"') -and $value.EndsWith('"')) -or
                ($value.StartsWith("'") -and $value.EndsWith("'"))
            )) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            if ($name) {
                [Environment]::SetEnvironmentVariable($name, $value, "Process")
            }
        }
    }
}

if (-not $Config) {
    if (-not $env:GEMINI_API_KEY_1 -or $env:GEMINI_API_KEY_1 -like "PASTE_*") {
        throw "GEMINI_API_KEY_1 is not set. Copy .env.example to .env and add your Gemini API key."
    }
    if (-not $env:LITELLM_MASTER_KEY) {
        throw "LITELLM_MASTER_KEY is not set. Add it to .env."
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

Write-Host "Config: $configFile"
Write-Host "LiteLLM: http://127.0.0.1:4000/v1 (model: gemini-free-cascade)"
& cmd.exe /c "`"$litellm`" --config `"$configFile`" --host 127.0.0.1 --port 4000 >> `"$logFile`" 2>&1"
