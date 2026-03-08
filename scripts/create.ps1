param (
    [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, HelpMessage = "作成するディレクトリの構成要素（例: abc 386 e）を入力してください。")]
    [ValidateNotNullOrEmpty()]
    [string[]]$Paths
)

Write-Host "Start to Create"

# 設定と仮想環境のアクティベート
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location

# テンプレートディレクトリのパス
$templatePath = Join-Path $initialLocation "template"

# テンプレートの存在確認
if (-not (Test-Path $templatePath)) {
    Write-Error "テンプレートディレクトリが見つかりません: $templatePath"
    exit 1
}

# ターゲットパスの生成
# PS7 では Join-Path に配列をそのまま渡して結合可能
$targetPath = Join-Path $initialLocation @Paths

# ディレクトリの作成
# -Force で既存でもエラーにならない
New-Item -ItemType Directory -Force -Path $targetPath

# テンプレートのコピー（上書き防止）
# -Force を付けないことで、既存ファイルがある場合は例外（Stop）が発生する
# \* を指定して中身だけをコピー
$templateContent = Join-Path $templatePath "*"
Copy-Item -Path $templateContent -Destination $targetPath -Recurse

Write-Host "Finish to Create ($targetPath)"

# エディタ起動
$mainFilePath = Join-Path $targetPath "main.py"

if ((Get-Command code -ErrorAction SilentlyContinue) -and (Test-Path $mainFilePath)) {
    code $mainFilePath
}
