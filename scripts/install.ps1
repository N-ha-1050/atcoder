Write-Host "Start to Install"

# 設定
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location
Import-Module (Join-Path $PSScriptRoot "config.ps1")

# 仮想環境の作成とアクティベート
$venvPath = Join-Path $initialLocation ".venv-$Env:AC_CPYTHON_VERSION"

pymanager exec -V:$Env:AC_CPYTHON_VERSION -m venv $venvPath --upgrade-deps # --upgrade-deps は Python 3.8 以降で利用可能
& (Join-Path $venvPath "Scripts" "Activate.ps1")
# python -m pip install -U pip setuptools # setuptools は 3.12 以降で利用不可

# 一時ディレクトリの作成

$tmpPath = Join-Path $initialLocation "tmp_$(New-Guid)"
New-Item -Path $tmpPath -ItemType Directory
Set-Location $tmpPath

try {

    # install を PowerShell に移植したものを実行
    $installScriptPath = Join-Path $PSScriptRoot $Env:AC_CPYTHON_VERSION "install.ps1"
    if (-not (Test-Path $installScriptPath)) {
        Write-Error "install.ps1 が見つかりません: $installScriptPath"
        exit 1
    }
    & $installScriptPath
} finally {

    # クリーンアップ
    Set-Location $initialLocation
    if (Test-Path $tmpPath -PathType Container) {
        Remove-Item -Recurse -Force $tmpPath
    }

    deactivate
}

Write-Host "Finish to Install"
