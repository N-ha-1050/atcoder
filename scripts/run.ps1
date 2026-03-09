param (
    [Parameter(Mandatory = $false)]
    [Alias("in", "i")]
    [string]$InFile = "",

    [Parameter(Mandatory = $false)]
    [Alias("out", "o")]
    [string]$OutFile = "",

    [Parameter(Mandatory = $false)]
    [Alias("ans", "a")]
    [string]$AnsFile = "",

    [Parameter(Mandatory = $false)]
    [Alias("use-default-in", "di")]
    [switch]$UseDefaultInFile = $false,

    [Parameter(Mandatory = $false)]
    [Alias("in-dir", "id")]
    [string]$InDirectory = "",

    [Parameter(Mandatory = $false)]
    [Alias("out-dir", "od")]
    [string]$OutDirectory = "",

    [Parameter(Mandatory = $false)]
    [Alias("ans-dir", "ad")]
    [string]$AnsDirectory = "",

    [Parameter(Mandatory = $false)]
    [Alias("use-default-in-dir", "did")]
    [switch]$UseDefaultInDirectory = $false,

    [Parameter(
        ValueFromRemainingArguments = $true, 
        Mandatory = $true, 
        HelpMessage = "実行するディレクトリの構成要素（例: abc386 e）を入力してください。",
        Position = 0
    )]
    [ValidateNotNullOrEmpty()]
    [string[]]$Paths
)

Write-Host "Start to Run"

# モジュールのインポート
Import-Module (Join-Path $PSScriptRoot "config.ps1")
Import-Module (Join-Path $PSScriptRoot "modules" "TmpDir")
Import-Module (Join-Path $PSScriptRoot "modules" "Venv")

# 設定
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location

# 仮想環境のアクティベート
Enable-Venv $initialLocation

# targetPath の生成
$targetPath = Join-Path $initialLocation @Paths
$targetMainFilePath = Join-Path $targetPath "main.py"
if (-not (Test-Path $targetMainFilePath -PathType Leaf)) {
    Write-Error "main.py が見つかりません: $targetMainFilePath"
    exit 1
}

# 入力ファイルと出力ファイルと正解ファイル
$existInFileParam = $InFile -ne ""
$existOutFileParam = $OutFile -ne ""
$existAnsFileParam = $AnsFile -ne ""
$existInDirectoryParam = $InDirectory -ne ""
$existOutDirectoryParam = $OutDirectory -ne ""
$existAnsDirectoryParam = $AnsDirectory -ne ""

$inFilePath = if ($existInFileParam) { $InFile } elseif ($UseDefaultInFile) { Join-Path $targetPath "in.txt" } else { "" }
$inDirectoryPath = if ($existInDirectoryParam) { $InDirectory } elseif ($UseDefaultInDirectory) { Join-Path $targetPath "in" } else { "" }

# デフォルト値の設定
if ($inFilePath -eq "" -and $inDirectoryPath -eq "") {
    $inFilePath = Join-Path $targetPath "in.txt"
}

if (($inFilePath -ne "") -and (-not (Test-Path $inFilePath -PathType Leaf))) {
    Write-Error "入力ファイルが見つかりません: $inFilePath"
    exit 1
}
if (($inDirectoryPath -ne "") -and (-not (Test-Path $inDirectoryPath -PathType Container))) {
    Write-Error "入力ディレクトリが見つかりません: $inDirectoryPath"
    exit 1
}

$outFilePath = ""
$ansFilePath = ""
$outDirectoryPath = ""
$ansDirectoryPath = ""


if ($inFilePath -ne "") {
    $outFilePath = if ($existOutFileParam) { $OutFile } else { Join-Path $targetPath "out.txt" }
    $ansFilePath = if ($existAnsFileParam) { $AnsFile } else { Join-Path $targetPath "ans.txt" }
}

if ($inDirectoryPath -ne "") {
    $outDirectoryPath = if ($existOutDirectoryParam) { $OutDirectory } else { Join-Path $targetPath "out" }
    $ansDirectoryPath = if ($existAnsDirectoryParam) { $AnsDirectory } else { Join-Path $targetPath "ans" }

    if (-not (Test-Path $outDirectoryPath -PathType Container)) {
        New-Item -Path $outDirectoryPath -ItemType Directory
    }
}

# 一時ディレクトリの作成
$tmpPath = New-TmpDir $initialLocation
Set-Location $tmpPath

try {

    # main.py を一時ディレクトリにコピー
    $mainFilePath = Join-Path $tmpPath "Main.py"
    Copy-Item -Path $targetMainFilePath -Destination $mainFilePath

    # compile を PowerShell に移植したものを実行
    $compileScriptPath = Join-Path $PSScriptRoot $Env:AC_CPYTHON_VERSION "compile.ps1"
    if (-not (Test-Path $compileScriptPath)) {
        Write-Error "compile.ps1 が見つかりません: $compileScriptPath"
        exit 1
    }
    cmd /c "echo. | powershell -ExecutionPolicy RemoteSigned -File $compileScriptPath"

    # execute を PowerShell に移植したものを実行
    $executeScriptPath = Join-Path $PSScriptRoot $Env:AC_CPYTHON_VERSION "execute.ps1"
    if (-not (Test-Path $executeScriptPath)) {
        Write-Error "execute.ps1 が見つかりません: $executeScriptPath"
        exit 1
    }
    if ($inFilePath -ne "") {
        # ファイルの場合
        $time = Measure-Command {cmd /c "powershell -ExecutionPolicy RemoteSigned -File $executeScriptPath < $inFilePath > $outFilePath"}
        Write-Host ("実行時間: {0:f2} ms" -f $time.TotalMilliseconds)

        if (Test-Path $ansFilePath -PathType Leaf) {
            $objects = @{
                ReferenceObject = (Get-Content -Path $ansFilePath)
                DifferenceObject = (Get-Content -Path $outFilePath)
            }
            $compareResult = Compare-Object @objects
            if ($compareResult) {
                Write-Host "WA"
                $compareResult | ForEach-Object {
                    if ($_.SideIndicator -eq "<=") {
                        Write-Host ("  {0} (Expected)" -f $_.InputObject) -ForegroundColor Green
                    } elseif ($_.SideIndicator -eq "=>") {
                        Write-Host ("  {0} (Actual)" -f $_.InputObject) -ForegroundColor Red
                    }
                }
            } else {
                Write-Host "AC"
            }
        } else {
            Write-Host "正解ファイルが見つからないためチェックをスキップします: $ansFilePath"
        }
    }
    if ($inDirectoryPath -ne "") {
        # ディレクトリの場合
        $inFiles = @(Get-ChildItem -Path $inDirectoryPath -File)
        $results = $inFiles | ForEach-Object -Parallel {
            $inFile = $_.FullName
            $outFile = Join-Path $Using:outDirectoryPath $_.Name
            $time = Measure-Command {cmd /c "powershell -ExecutionPolicy RemoteSigned -File $Using:executeScriptPath < $inFile > $outFile"}
            $ms = $time.TotalMilliseconds
            Write-Host ("実行時間 ($($_.Name)):`t{0:f2} ms" -f $ms)

            $ansFile = Join-Path $Using:ansDirectoryPath $_.Name
            if (Test-Path $ansFile -PathType Leaf) {
                $objects = @{
                    ReferenceObject = (Get-Content -Path $ansFile)
                    DifferenceObject = (Get-Content -Path $outFile)
                }
                $compareResult = Compare-Object @objects
                if ($compareResult) {
                    Write-Host "WA ($($_.Name))"
                    $compareResult | ForEach-Object {
                        if ($_.SideIndicator -eq "<=") {
                            Write-Host ("  {0} (Expected)" -f $_.InputObject) -ForegroundColor Green
                        } elseif ($_.SideIndicator -eq "=>") {
                            Write-Host ("  {0} (Actual)" -f $_.InputObject) -ForegroundColor Red
                        }
                    }
                } else {
                    Write-Host "AC ($($_.Name))"
                }
            } else {
                Write-Host "正解ファイルが見つからないためチェックをスキップします: $ansFile"
            }
            return @{FileName = $_.Name; TimeMs = $ms}
        } -ThrottleLimit 10

        $stats = $results | Measure-Object -Property TimeMs -Average -Maximum
        Write-Host ("平均実行時間: {0:f2} ms" -f $stats.Average)
        Write-Host ("最大実行時間: {0:f2} ms" -f $stats.Maximum)
    }
} finally {

    # クリーンアップ
    Set-Location $initialLocation
    Remove-TmpDir $tmpPath
    Disable-Venv
}

Write-Host "Finish to Run"