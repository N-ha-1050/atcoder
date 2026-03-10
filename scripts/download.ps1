param (
    [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, HelpMessage = "作成するディレクトリの構成要素（例: abc 386 e）を入力してください。")]
    [ValidateNotNullOrEmpty()]
    [string[]]$Paths
)

Write-Host "Start to Download"

# モジュールのインポート
Import-Module (Join-Path $PSScriptRoot "config.ps1")
Import-Module (Join-Path $PSScriptRoot "modules" "AtCoder")

# 設定
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location

# targetPath の生成
$targetPath = Join-Path $initialLocation @Paths
if (-not (Test-Path $targetPath -PathType Container)) {
    Write-Error "ディレクトリが見つかりません: $targetPath"
    exit 1
}

$samples = Invoke-ACSample -BasePath $initialLocation @Paths

$inDirectoryPath = Join-Path $targetPath "in"
if (-not (Test-Path $inDirectoryPath -PathType Container)) {
    New-Item -ItemType Directory -Path $inDirectoryPath
}

$ansDirectoryPath = Join-Path $targetPath "ans"
if (-not (Test-Path $ansDirectoryPath -PathType Container)) {
    New-Item -ItemType Directory -Path $ansDirectoryPath
}

$inFilePath = Join-Path $targetPath "in.txt"
$ansFilePath = Join-Path $targetPath "ans.txt"

$samples.Inputs.Keys | ForEach-Object {
    $num = $_
    $content = $samples.Inputs[$num]
    $filePath = Join-Path $inDirectoryPath "${num}.txt"
    Set-Content -Path $filePath -Value $content -Encoding UTF8
    if ($num -eq "1") {
        Set-Content -Path $inFilePath -Value $content -Encoding UTF8
    }
    Write-Host "保存完了: 入力例 $num ($filePath)"
}

$samples.Outputs.Keys | ForEach-Object {
    $num = $_
    $content = $samples.Outputs[$num]
    $filePath = Join-Path $ansDirectoryPath "${num}.txt"
    Set-Content -Path $filePath -Value $content -Encoding UTF8
    if ($num -eq "1") {
        Set-Content -Path $ansFilePath -Value $content -Encoding UTF8
    }
    Write-Host "保存完了: 出力例 $num ($filePath)"
}

Write-Host "Finish to Download"