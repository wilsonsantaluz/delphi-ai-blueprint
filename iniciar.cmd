@echo off
rem Builds, deploys to build\deploy and starts API + desktop. Login: test / test.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\deploy-local.ps1" -Run %*
if errorlevel 1 pause
