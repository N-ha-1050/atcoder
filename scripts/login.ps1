Write-Host "Start to Login"

# モジュールのインポート
Import-Module (Join-Path $PSScriptRoot "modules" "TmpDir")

# 設定
$ErrorActionPreference = "Stop"
$initialLocation = Get-Location

# SDK の存在チェック
$libPath = Join-Path $PSScriptRoot "lib"

if (-not (Get-ChildItem -Path $libPath -Filter "Microsoft.Web.WebView2.Core.dll" -Recurse)) {
    Write-Host "WebView2 SDK が見つかりません。NuGet から取得を開始します。"
    Install-Package -Name Microsoft.Web.WebView2 -ProviderName NuGet -Destination $libPath
}

# DLL のパスを特定
$coreDll = Get-ChildItem -Path $libPath -Filter "Microsoft.Web.WebView2.Core.dll" -Recurse | Where-Object { $_.FullName -match 'netcoreapp3\.0' } | Select-Object -First 1
$wpfDll  = Get-ChildItem -Path $libPath -Filter "Microsoft.Web.WebView2.Wpf.dll" -Recurse | Where-Object { $_.FullName -match 'netcoreapp3\.0' } | Select-Object -First 1

if (-not $coreDll -or -not $wpfDll) {
    Write-Error "DLL の特定に失敗しました。lib フォルダを確認してください。"
    exit 1
}

$loaderDll = Get-ChildItem -Path $libPath -Filter "WebView2Loader.dll" -Recurse | Where-Object { $_.FullName -match 'x64' } | Select-Object -First 1

if (-not $loaderDll) {
    Write-Error "WebView2Loader.dll が見つかりません。lib フォルダを確認してください。"
    exit 1
}

# ネイティブ DLL を Core DLL と同じ場所に配置
$loaderDestPath = Join-Path (Split-Path $coreDll.FullName) "WebView2Loader.dll"
if (-not (Test-Path $loaderDestPath -PathType Leaf)) {
    Copy-Item -Path $loaderDll.FullName -Destination $loaderDestPath
}

# DLL のロード
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -Path $coreDll.FullName
Add-Type -Path $wpfDll.FullName

# UI の構築
$window = New-Object System.Windows.Window
$window.Title = "ログイン後にウィンドウを閉じてください"
$window.Width = 1000
$window.Height = 850

$webView = New-Object Microsoft.Web.WebView2.Wpf.WebView2
$window.Content = $webView

# 初期化処理
$tmpPath = Join-Path $initialLocation ".tmp_webview2_session"
$window.Add_Loaded({
    $envTask = [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::CreateAsync($null, $tmpPath)
    
    while (-not $envTask.IsCompleted) {
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([System.Windows.Threading.DispatcherPriority]::Background, [action]{})
        Start-Sleep -Milliseconds 10
    }
    
    $initTask = $webView.EnsureCoreWebView2Async($envTask.Result)
    while (-not $initTask.IsCompleted) {
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([System.Windows.Threading.DispatcherPriority]::Background, [action]{})
        Start-Sleep -Milliseconds 10
    }

    $webView.Source = [System.Uri]::new("https://atcoder.jp/login")
})

# 終了時のクッキー回収
$window.Add_Closing({
    $cookieTask = $webView.CoreWebView2.CookieManager.GetCookiesAsync("https://atcoder.jp")
    while (-not $cookieTask.IsCompleted) {
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([System.Windows.Threading.DispatcherPriority]::Background, [action]{})
        Start-Sleep -Milliseconds 10
    }
    $capturedCookies = $cookieTask.Result
    
    $script:cookieData = $capturedCookies | ForEach-Object {
        [PSCustomObject]@{
            Name   = $_.Name
            Value  = $_.Value
            Path   = $_.Path
            Domain = $_.Domain
        }
    }
})

# 実行
$window.ShowDialog() | Out-Null

# 終了後の保存処理
if ($null -ne $script:cookieData) {
    $clixmlPath = Join-Path $initialLocation "atcoder_session.xml"
    $script:cookieData | Export-Clixml -Path $clixmlPath
    Write-Host "セッションの保存に成功しました: $clixmlPath"
}

Write-Host "Finish to Login"