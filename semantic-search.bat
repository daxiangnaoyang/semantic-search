@echo off
REM semantic-search.bat
REM 语义检索快捷启动脚本
REM OpenClaw Semantic Search Skill v1.0.0

setlocal

set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%scripts\semantic-search.ps1"

powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %*

endlocal
