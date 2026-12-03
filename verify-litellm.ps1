$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$envFile = Join-Path $root ".env"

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

$keyNames = Get-ChildItem Env: | Where-Object { $_.Name -match "^GEMINI_API_KEY_\d+$" } |
    Sort-Object { [int]($_.Name -replace "^GEMINI_API_KEY_", "") } |
    ForEach-Object { $_.Name }

if (-not $keyNames) {
    throw "No GEMINI_API_KEY_* found in environment. Add keys to $envFile"
}

Write-Host "Found $($keyNames.Count) Gemini keys: $($keyNames -join ', ')"

foreach ($name in $keyNames) {
    $key = [Environment]::GetEnvironmentVariable($name, "Process")
    if (-not $key -or $key -like "PASTE_*") {
        Write-Host "$name : SKIPPED (placeholder)"
        continue
    }
    try {
        $uri = "https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000"
        $res = Invoke-RestMethod -Uri $uri -Headers @{ "x-goog-api-key" = $key } -TimeoutSec 30
        $free = $res.models | Where-Object { $_.name -match "gemini-(4-hydrogen|3\.8-flash|3\.6-flash|3\.5-flash-lite|3\.1-flash-lite)$" }
        Write-Host "$name : OK, models=$($res.models.Count)"
        $free | ForEach-Object { Write-Host "  $($_.name)  $($_.displayName)" }
    } catch {
        $msg = $_.Exception.Message
        if ($_.Exception.Response) {
            $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
            $msg = $reader.ReadToEnd()
        }
        Write-Host "$name : FAIL - $msg"
    }
}

try {
    Invoke-RestMethod -Uri "http://127.0.0.1:4000/health/liveliness" -TimeoutSec 3 | Out-Null
} catch {
    throw "Proxy is not alive. Restart it: powershell -File $root\restart-litellm.ps1"
}

try {
    $deployments = Invoke-RestMethod -Uri "http://127.0.0.1:4000/model/info" -Headers @{ Authorization = "Bearer $env:LITELLM_MASTER_KEY" } -TimeoutSec 10
    Write-Host "Deployments registered: $($deployments.data.Count)"
} catch {
    Write-Host "Deployment count unavailable: $($_.Exception.Message)"
}

$body = @{
    model    = "gemini-free-cascade"
    messages = @(@{ role = "user"; content = "Reply exactly: OK" })
    max_tokens = 200
} | ConvertTo-Json -Depth 6
$bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($body)

try {
    $resp = Invoke-WebRequest -Uri "http://127.0.0.1:4000/v1/chat/completions" `
        -Method Post `
        -Headers @{ Authorization = "Bearer $env:LITELLM_MASTER_KEY"; "Content-Type" = "application/json; charset=utf-8" } `
        -Body $bodyBytes -UseBasicParsing -TimeoutSec 180
    $json = $resp.Content | ConvertFrom-Json
    $content = [string]$json.choices[0].message.content
    if ($resp.StatusCode -ne 200 -or [string]::IsNullOrWhiteSpace($content)) {
        throw "Empty completion content (finish_reason=$($json.choices[0].finish_reason)). Check quota and upstream availability."
    }
    Write-Host "CASCADE OK: $content"
    Write-Host "Served by (id):   $($resp.Headers['x-litellm-model-id'])"
    Write-Host "Served by (name): $($resp.Headers['x-litellm-model-name'])"
} catch {
    $msg = $_.Exception.Message
    if ($_.Exception.Response) {
        $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        $msg = $reader.ReadToEnd()
    }
    Write-Host "CASCADE FAIL: $msg"
    exit 1
}
