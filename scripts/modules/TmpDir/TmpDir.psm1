function New-TmpDir {
    param (
        [Parameter(Mandatory = $true)]
        [string]$BasePath
    )

    $tmpPath = Join-Path $BasePath "tmp_$(New-Guid)"
    New-Item -Path $tmpPath -ItemType Directory | Out-Null
    return $tmpPath
}

function Remove-TmpDir {
    param (
        [Parameter(Mandatory = $true)]
        [string]$TmpPath
    )

    if (Test-Path $TmpPath -PathType Container) {
        Remove-Item -Recurse -Force $TmpPath
    }
}