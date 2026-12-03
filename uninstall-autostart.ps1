$ErrorActionPreference = "Stop"
$startup = [Environment]::GetFolderPath("Startup")
$vbsPath = Join-Path $startup "litellm-proxy.vbs"

if (Test-Path -LiteralPath $vbsPath) {
    Remove-Item -LiteralPath $vbsPath -Force
    Write-Host "Autostart removed: $vbsPath"
} else {
    Write-Host "Autostart is not installed."
}
