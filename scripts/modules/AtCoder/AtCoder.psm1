function Get-ACProblemUrl {
    param (
        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $contestId = $Paths[0]
    $problemId = $Paths[1]

    $contestUrl = "https://atcoder.jp/contests/$($contestId)/tasks/$($contestId)_$($problemId)"
    return $contestUrl
}

function Invoke-ACProblemRequest {
    param (
        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $problemUrl = Get-ACProblemUrl @Paths
    $response = Invoke-WebRequest -Uri $problemUrl -UseBasicParsing
    return $response
}

function Invoke-ACSample {
    param (
        [Parameter(ValueFromRemainingArguments = $true, Mandatory = $true, Position=0)]
        [string[]]$Paths
    )

    $response = Invoke-ACProblemRequest @Paths
    $html = $response.Content

    $inputPattern  = "(?s)<h3>Sample Input (\d+)</h3>\s*<pre>(.*?)</pre>"
    $outputPattern = "(?s)<h3>Sample Output (\d+)</h3>\s*<pre>(.*?)</pre>"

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