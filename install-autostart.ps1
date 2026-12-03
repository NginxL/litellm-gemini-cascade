$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$envFile = Join-Path $root ".env"
$startup = [Environment]::GetFolderPath("Startup")
$vbsPath = Join-Path $startup "litellm-proxy.vbs"

if (-not (Test-Path -LiteralPath $envFile)) {
    throw ".env not found. Copy .env.example to .env and add your Gemini API key first."
}

$content = @"
Set shell = CreateObject("WScript.Shell")
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""$root\start-litellm.ps1""", 0, False
"@

Set-Content -LiteralPath $vbsPath -Value $content -Encoding ASCII
Write-Host "Autostart installed: $vbsPath"
Write-Host "Re-run this script after moving the repository."
Write-Host "Remove with: powershell -ExecutionPolicy Bypass -File .\uninstall-autostart.ps1"
