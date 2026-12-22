# Lito · 一键重新签名构建并安装到当前连接的手机（USB 或无线调试均可）
# 用法（在项目根目录下）：
#   powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1
#   powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1 -StudioPath "D:\DevEco Studio"
#   powershell -ExecutionPolicy Bypass -File .\tools\deploy.ps1 -Release
param(
  [string]$StudioPath = $env:DEVECO_STUDIO,
  [switch]$Release
)
$ErrorActionPreference = 'Stop'

if (-not $StudioPath) {
  $StudioPath = 'C:\Program Files\Huawei\DevEco Studio'
}
$studio = $StudioPath
if (-not (Test-Path $studio)) {
  throw "找不到 DevEco Studio 路径：$studio。请用 -StudioPath 或环境变量 DEVECO_STUDIO 指定安装目录。"
}
$project = Split-Path -Parent $PSScriptRoot
$hdc = Join-Path $studio 'sdk\default\openharmony\toolchains\hdc.exe'
$hap = Join-Path $project 'entry\build\default\outputs\default\entry-default-signed.hap'
$buildMode = 'debug'
if ($Release) {
  $buildMode = 'release'
}

# 关键：签名工具需要 DevEco 自带的 JDK 21，系统里旧的 Java 8 会报 Init keystore failed
$env:DEVECO_SDK_HOME = Join-Path $studio 'sdk'
$env:NODE_HOME = Join-Path $studio 'tools\node'
$env:JAVA_HOME = Join-Path $studio 'jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:NODE_HOME;$env:Path"

Push-Location $project
try {
  & (Join-Path $studio 'tools\hvigor\bin\hvigorw.bat') assembleHap --mode module -p product=default -p module=entry@default -p buildMode=$buildMode --no-daemon
  if ($LASTEXITCODE -ne 0) { throw 'hvigor 构建失败' }

  $targets = & $hdc list targets
  if (-not $targets -or $targets -match 'Empty') { throw '没有发现已连接的设备：请确认无线调试/USB 调试仍在线' }

  & $hdc install -r $hap
  if ($LASTEXITCODE -ne 0) { throw '安装失败' }

  & $hdc shell aa force-stop com.cyun.fuguang | Out-Null
  & $hdc shell aa start -a EntryAbility -b com.cyun.fuguang
} finally {
  Pop-Location
}
