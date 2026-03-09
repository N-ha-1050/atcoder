function Set-PythonVersion {
    param (
        [Parameter(Mandatory = $true)]
        [string]$PythonVersion
    )

    $Env:AC_CPYTHON_VERSION = $PythonVersion
}

function Get-PythonVersion {
    return $Env:AC_CPYTHON_VERSION
}

function Get-VenvPath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$BasePath
    )

    $PythonVersion = Get-PythonVersion
    $venvPath = Join-Path $BasePath ".venv-$PythonVersion"
    return $venvPath
}

function New-Venv {
    param (
        [Parameter(Mandatory = $true)]
        [string]$BasePath
    )

    $venvPath = Get-VenvPath $BasePath
    pymanager exec -V:$PythonVersion -m venv $venvPath --upgrade-deps
}

function Enable-Venv {
    param (
        [Parameter(Mandatory = $true)]
        [string]$BasePath
    )

    $venvPath = Get-VenvPath $BasePath
    & (Join-Path $venvPath "Scripts" "Activate.ps1")
}

function Disable-Venv {
    $deactivateCommand = Get-Command deactivate -ErrorAction SilentlyContinue
    if ($deactivateCommand) {
        deactivate
    }
}