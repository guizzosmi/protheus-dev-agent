@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0skill\protheus-ciclo-dev\scripts\criar-credencial.ps1" %*
