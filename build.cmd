@echo off
rem Atalho para o build.ps1 sem depender da politica de execucao do PowerShell.
rem Uso: build.cmd [-Mode debug^|release] [-Tests] [-RunTests] [-Clean] [-RebuildDeps]
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1" %*
exit /b %ERRORLEVEL%
