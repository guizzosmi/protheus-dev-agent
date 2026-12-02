@echo off
set S=%USERPROFILE%\.protheus\protheus-server.ps1
if not exist "%S%" set S=%~dp0skill\protheus-ciclo-dev\scripts\protheus-server.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File "%S%" -Configurar %*
