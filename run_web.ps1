param(
    [string]$FlutterRoot = "E:\DevTools\Flutter\flutter",
    [int]$Port = 8090,
    [string]$Device = "chrome",
    [switch]$Clean
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $projectRoot

$flutter = Join-Path $FlutterRoot "bin\flutter.bat"
if (-not (Test-Path $flutter)) {
    Write-Host "[错误] 未找到 flutter.bat：$flutter" -ForegroundColor Red
    Write-Host "请确认 FlutterRoot 路径是否正确。"
    exit 1
}

Write-Host "[信息] 项目目录：$projectRoot"
Write-Host "[信息] Flutter 路径：$flutter"
Write-Host "[信息] 目标设备：$Device，端口：$Port"

if ($Clean) {
    Write-Host "[步骤] 执行 flutter clean..."
    & $flutter clean
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host "[步骤] 执行 flutter pub get..."
& $flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[步骤] 启动 Web 调试..."
& $flutter run -d $Device --web-port $Port
exit $LASTEXITCODE
