param([ValidateSet(12,217)][int]$Div = 12)
$ErrorActionPreference = 'Stop'
$rtl = Join-Path $PSScriptRoot '../riscv-cpu.srcs/sources_1/new'
$src = (Get-ChildItem $rtl -Recurse -Filter *.v | Where-Object Name -ne 'basys3_top.v').FullName
$work = New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot "build/uart_$Div")
Copy-Item -LiteralPath "$PSScriptRoot/firmware_c.mem" -Destination $work
Copy-Item -LiteralPath "$PSScriptRoot/build/uart_pc.hex" -Destination $work
Push-Location $work
try {
    $defines = if ($Div -eq 217) { @('-d','BOARD_BAUD') } else { @() }
    xvlog -i "$rtl/include" @defines $src "$PSScriptRoot/tb_c.v"
    if ($LASTEXITCODE) { throw 'xvlog failed' }
    xelab tb_c -s sim_c -timescale 1ns/1ps
    if ($LASTEXITCODE) { throw 'xelab failed' }
    xsim sim_c -runall -log sim_c.log
    if ($LASTEXITCODE) { throw 'xsim failed' }
    python "$PSScriptRoot/check.py"
    if ($LASTEXITCODE) { throw 'UART check failed' }
} finally { Pop-Location }
