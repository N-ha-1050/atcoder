function Get-ACProblemUrl {
    param (
        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths,

        [Parameter(Mandatory = $false)]
        [string]$Lang = ""
    )

    $contestId = $Paths[0]
    $problemId = $Paths[1]

    $searchParam = ""
    if ($Lang -eq "en") {
        $searchParam = "?lang=en"
    } elseif ($Lang -eq "ja") {
        $searchParam = "?lang=ja"
    }
    $contestUrl = "https://atcoder.jp/contests/$($contestId)/tasks/$($contestId)_$($problemId)$($searchParam)"
    return $contestUrl
}

function Get-ACSession {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = ""
    )

    if ($BasePath -eq "") {
        return $null
    }

    $sessionFilePath = Join-Path $BasePath ".atcoder_session.xml"
    if (-not (Test-Path $sessionFilePath -PathType Leaf)) {
        Write-Warning "セッションファイルが見つかりません: $sessionFilePath"
        return $null
    }

    $savedCookies = Import-Clixml -Path $sessionFilePath
    $session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    $savedCookies | ForEach-Object {
        try {
            $cookie = New-Object System.Net.Cookie($_.Name, $_.Value, $_.Path, $_.Domain)
            $session.Cookies.Add($cookie)
        } catch {
            Write-Warning "Cookie の復元に失敗しました: $($_.Name)"
        }
    }
    return $session
}

function Invoke-ACRequest {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = "",

        [Parameter(Mandatory = $true, Position=0)]
        [string]$Url
    )

    $session = Get-ACSession -BasePath $BasePath

    if ($null -eq $session) {
        $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -ErrorAction Stop
        return $response
    }

    $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -WebSession $session -ErrorAction Stop
    return $response
}

function Invoke-ACSample {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = "",

        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $problemUrl = Get-ACProblemUrl @Paths -Lang "en"
    $response = Invoke-ACRequest -Url $problemUrl -BasePath $BasePath

    $html = $response.Content

    $inputPattern  = "(?s)<h3>(?:Sample Input|Input Example) #?(\d+)</h3>\s*<pre>(.*?)</pre>"
    $outputPattern = "(?s)<h3>(?:Sample Output|Output Example) #?(\d+)</h3>\s*<pre>(.*?)</pre>"

    $inputs = @{}
    $outputs = @{}

    # インプットの抽出と格納
    [regex]::Matches($html, $inputPattern) | ForEach-Object {
        $num = $_.Groups[1].Value
        $content = $_.Groups[2].Value.Trim()
        $inputs[$num] = $content
    }

    # アウトプットの抽出と格納
    [regex]::Matches($html, $outputPattern) | ForEach-Object {
        $num = $_.Groups[1].Value
        $content = $_.Groups[2].Value.Trim()
        $outputs[$num] = $content
    }

    if ($inputs.Count -ne 0 -and $outputs.Count -ne 0) {
        return [PSCustomObject]@{
            Inputs  = $inputs
            Outputs = $outputs
        }
    }

    # 日本語版で再試行
    $problemUrl = Get-ACProblemUrl @Paths -Lang "ja"
    $response = Invoke-ACRequest -Url $problemUrl -BasePath $BasePath

    $html = $response.Content

    $inputPattern  = "(?s)<h3>(?:入力例) ?(\d+)</h3>\s*<pre>(.*?)</pre>"
    $outputPattern = "(?s)<h3>(?:出力例) ?(\d+)</h3>\s*<pre>(.*?)</pre>"

    $inputs = @{}
    $outputs = @{}

    # インプットの抽出と格納
    [regex]::Matches($html, $inputPattern) | ForEach-Object {
        $num = $_.Groups[1].Value
        $content = $_.Groups[2].Value.Trim()
        $inputs[$num] = $content
    }

    # アウトプットの抽出と格納
    [regex]::Matches($html, $outputPattern) | ForEach-Object {
        $num = $_.Groups[1].Value
        $content = $_.Groups[2].Value.Trim()
        $outputs[$num] = $content
    }

    if ($inputs.Count -ne 0 -and $outputs.Count -ne 0) {
        return [PSCustomObject]@{
            Inputs  = $inputs
            Outputs = $outputs
        }
    }

    Write-Warning "サンプルケースの抽出に失敗しました。"

    return [PSCustomObject]@{
        Inputs  = $inputs
        Outputs = $outputs
    }
}

function Invoke-ACLogin {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = ""
    )

    # SDK の準備
    $libPath = Join-Path $BasePath "lib"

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
    $window.Title = "ログイン - AtCoder | ログイン後にウィンドウを閉じてください"
    $window.Width = 1280
    $window.Height = 720

    $webView = New-Object Microsoft.Web.WebView2.Wpf.WebView2
    $window.Content = $webView

    # 初期化処理
    $tmpPath = Join-Path $BasePath ".tmp_webview2_session"
    $loginUrl = "https://atcoder.jp/login"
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

        $webView.Source = [System.Uri]::new($loginUrl)
    })

    # 終了時のクッキー回収
    $cookieUrl = "https://atcoder.jp"
    $window.Add_Closing({
        $cookieTask = $webView.CoreWebView2.CookieManager.GetCookiesAsync($cookieUrl)
        while (-not $cookieTask.IsCompleted) {
            [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([System.Windows.Threading.DispatcherPriority]::Background, [action]{})
            Start-Sleep -Milliseconds 10
        }

        $cookies = $cookieTask.Result
        $script:cookieData = $cookies | ForEach-Object {
            [PSCustomObject]@{
                Name   = $_.Name
                Value  = $_.Value
                Path   = $_.Path
                Domain = $_.Domain
            }
        }

    })
    
    # 実行
    Write-Host "AtCoder のログインページが表示されます。ログイン後にウィンドウを閉じてください。"
    $window.ShowDialog() | Out-Null

    # 終了後の保存処理
    if ($null -ne $script:cookieData) {
        $sessionFilePath = Join-Path $BasePath ".atcoder_session.xml"
        $script:cookieData | Export-Clixml -Path $sessionFilePath -Force
        return $sessionFilePath
    }
    return $null
}
