$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    wsl.exe --exec make
    if ($LASTEXITCODE) { throw 'Firmware build failed' }
} finally { Pop-Location }
