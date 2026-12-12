<#
.SYNOPSIS
    Build do NFeStudio (aplicativo e testes) com lazbuild, no Windows.

.DESCRIPTION
    Gera os binários Win64 a partir dos build modes Debug-Win64 e Release-Win64 de src\nfestudio.lpi.
    A build para Linux é feita no Linux, com build.sh (o Linux também compila para Windows).

.PARAMETER Mode
    debug (padrão) ou release.

.PARAMETER Tests
    Compila também o projeto de testes (sempre com informações de debug).

.PARAMETER RunTests
    Compila e executa os testes.

.PARAMETER Clean
    Apaga as units compiladas e os binários do destino antes da build.

.PARAMETER RebuildDeps
    Recompila também os pacotes (LCL, ACBr, Zeos, Fortes Report). Necessário após atualizar os
    componentes ou se a build falhar com "Can't find unit" em um pacote.

.EXAMPLE
    .\build.ps1 -Mode release

.EXAMPLE
    .\build.cmd -Mode debug -RunTests

.NOTES
    Variável de ambiente LAZBUILD: caminho do lazbuild.exe, se não estiver no PATH nem em C:\lazarus.
#>
[CmdletBinding()]
param(
    [ValidateSet('debug', 'release')]
    [string]$Mode = 'debug',
    [switch]$Tests,
    [switch]$RunTests,
    [switch]$Clean,
    [switch]$RebuildDeps
)

$ErrorActionPreference = 'Stop'
$Raiz = $PSScriptRoot
$ProjetoApp = Join-Path $Raiz 'src\nfestudio.lpi'
$ProjetoTestes = Join-Path $Raiz 'tests\nfestudiotests.lpi'
if ($RunTests) { $Tests = $true }

function Find-Lazbuild {
    if ($env:LAZBUILD) { return $env:LAZBUILD }
    $Comando = Get-Command lazbuild -ErrorAction SilentlyContinue
    if ($Comando) { return $Comando.Path }
    foreach ($Caminho in @('C:\lazarus\lazbuild.exe', (Join-Path $env:ProgramFiles 'Lazarus\lazbuild.exe'))) {
        if (Test-Path $Caminho) { return $Caminho }
    }
    throw 'lazbuild não encontrado; instale o Lazarus ou defina a variável LAZBUILD'
}

# apaga o conteúdo da pasta, preservando-a (e o .gitkeep das pastas versionadas)
function Clear-Pasta([string]$Pasta) {
    if (Test-Path $Pasta) {
        Get-ChildItem -Path $Pasta -Force | Where-Object { $_.Name -ne '.gitkeep' } |
            Remove-Item -Recurse -Force
    }
}

# executa o lazbuild gravando a saída completa em um log; no console ficam só erros e o resultado
function Invoke-Lazbuild([string]$Descricao, [string]$Log, [string[]]$Argumentos) {
    $Lista = @('-B')
    if ($RebuildDeps) { $Lista += '-r' }
    $Lista += $Argumentos
    # Start-Process junta os argumentos com espaço sem colocar aspas
    $Lista = $Lista | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    Write-Host "==> $Descricao"
    New-Item -ItemType Directory -Force -Path (Split-Path $Log) | Out-Null
    $LogErro = "$Log.err"
    $Processo = Start-Process -FilePath $Lazbuild -ArgumentList $Lista -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $Log -RedirectStandardError $LogErro
    Get-Content $LogErro | Add-Content $Log
    Remove-Item $LogErro
    if ($Processo.ExitCode -ne 0) {
        Select-String -Path $Log -Pattern '\) (Error|Fatal):|^Error:|^Fatal:' | Select-Object -First 20 |
            ForEach-Object { Write-Host $_.Line -ForegroundColor Red }
        Write-Host "falha: $Descricao (log completo: $Log)" -ForegroundColor Red
        if (Select-String -Path $Log -Pattern "Can't find unit" -Quiet) {
            Write-Host 'dica: pacotes compilados desatualizados; tente novamente com -RebuildDeps' -ForegroundColor Yellow
        }
        exit 1
    }
}

$Lazbuild = Find-Lazbuild
# pastas e build modes definidos em src\nfestudio.lpi
if ($Mode -eq 'debug') {
    $BuildMode = 'Debug-Win64'
    $BinarioApp = Join-Path $Raiz 'bin\win64\debug\nfestudio.exe'
} else {
    $BuildMode = 'Release-Win64'
    $BinarioApp = Join-Path $Raiz 'bin\win64\nfestudio.exe'
}
$BinarioTestes = Join-Path $Raiz 'bin\win64\tests\nfestudiotests.exe'

if ($Clean) {
    Clear-Pasta (Join-Path $Raiz "build\win64\$Mode")
    if (Test-Path $BinarioApp) { Remove-Item $BinarioApp -Force }
}
New-Item -ItemType Directory -Force -Path (Join-Path $Raiz "build\win64\$Mode"), (Split-Path $BinarioApp) | Out-Null
Invoke-Lazbuild "aplicativo $BuildMode" (Join-Path $Raiz "build\win64\lazbuild-app-$Mode.log") `
    @("--build-mode=$BuildMode", $ProjetoApp)
Write-Host "    $BinarioApp"

if ($Tests) {
    if ($Clean) {
        Clear-Pasta (Join-Path $Raiz 'build\win64\tests')
        Clear-Pasta (Join-Path $Raiz 'bin\win64\tests')
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $Raiz 'build\win64\tests'), (Split-Path $BinarioTestes) | Out-Null
    # o projeto de testes tem um único build mode (Linux); destino e pastas são trocados por parâmetro,
    # com caminhos relativos à pasta do projeto
    Invoke-Lazbuild 'testes Win64' (Join-Path $Raiz 'build\win64\lazbuild-tests.log') `
        @('--os=win64', '--cpu=x86_64', '--ws=win32', '--opt=-FU..\build\win64\tests',
          '--opt=-o..\bin\win64\tests\nfestudiotests.exe', $ProjetoTestes)
    Write-Host "    $BinarioTestes"
}

if ($RunTests) {
    Write-Host '==> executando os testes'
    & $BinarioTestes --all --format=plain
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Host 'build concluída'
