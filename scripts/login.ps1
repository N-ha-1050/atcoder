Write-Host "Start to Login"

# 設定
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location

# モジュールのインポート
Import-Module (Join-Path $PSScriptRoot "modules" "AtCoder")

# サンプル問題の取得
$problemUrl = Get-ACProblemUrl "practice" "1" -Lang "en"
try {
    $response = Invoke-ACRequest -BasePath $initialLocation -Url $problemUrl
    if ($response.StatusCode -eq 200) {
        Write-Warning "セッションは有効です。"
        $message = "ログインは不要ですが、ログインを開始しますか？"
        $options = @(
            [System.Management.Automation.Host.ChoiceDescription]::new("はい(&Y)", "ログインを開始します。")
            [System.Management.Automation.Host.ChoiceDescription]::new("いいえ(&N)", "ログインをせずに終了します。")
        )
        $result = $host.ui.PromptForChoice("ログインの確認", $message, $options, 1)
        if ($result -eq 1) {
            Write-Host "ログインをせずに終了します。"
            exit 0
        }
    }
} catch {
    Write-Host "セッションが無効な可能性があります。ログインを開始します。"
}

$sessionFilePath = Invoke-ACLogin -BasePath $initialLocation

Write-Host "Finish to Login: $sessionFilePath"