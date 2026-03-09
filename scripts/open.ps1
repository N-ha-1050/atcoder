param (
    [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, HelpMessage = "作成するディレクトリの構成要素（例: abc 386 e）を入力してください。")]
    [ValidateNotNullOrEmpty()]
    [string[]]$Paths
)

Write-Host "Start to Open"

# モジュールのインポート
Import-Module (Join-Path $PSScriptRoot "config.ps1")
Import-Module (Join-Path $PSScriptRoot "modules" "AtCoder")

# 設定
$ErrorActionPreference = "Stop"

$ACProblemUrl = Get-ACProblemUrl @Paths

Start-Process $ACProblemUrl