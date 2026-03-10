function Get-ACProblemUrl {
    param (
        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $contestId = $Paths[0]
    $problemId = $Paths[1]

    $contestUrl = "https://atcoder.jp/contests/$($contestId)/tasks/$($contestId)_$($problemId)?lang=en"
    return $contestUrl
}

function Invoke-ACProblemRequest {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = "",

        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $problemUrl = Get-ACProblemUrl @Paths

    $session = if ($BasePath -ne "") {
        $sessionFilePath = Join-Path $BasePath "atcoder_session.xml"
        if (-not (Test-Path $sessionFilePath -PathType Leaf)) {
            Write-Warning "セッションファイルが見つかりません: $sessionFilePath"
            $null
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
        $session
    } else {
        $null
    }

    $response = if ($null -ne $session) {
        Invoke-WebRequest -Uri $problemUrl -UseBasicParsing -WebSession $session -ErrorAction Stop
    } else {
        Invoke-WebRequest -Uri $problemUrl -UseBasicParsing -ErrorAction Stop
    }
    return $response
}

function Invoke-ACSample {
    param (
        [Parameter(Mandatory = $false)]
        [string]$BasePath = "",

        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $response = Invoke-ACProblemRequest -BasePath $BasePath @Paths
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

    return [PSCustomObject]@{
        Inputs  = $inputs
        Outputs = $outputs
    }
}