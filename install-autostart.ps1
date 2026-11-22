$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$startup = [Environment]::GetFolderPath("Startup")
$vbsPath = Join-Path $startup "litellm-proxy.vbs"

$content = @"
Set shell = CreateObject("WScript.Shell")
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""$root\start-litellm.ps1""", 0, False
"@

Set-Content -LiteralPath $vbsPath -Value $content -Encoding ASCII
Write-Host "Autostart installed: $vbsPath"
