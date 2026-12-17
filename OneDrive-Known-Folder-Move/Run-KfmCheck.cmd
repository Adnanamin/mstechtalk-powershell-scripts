@echo off
rem MSTechTalk: read-only OneDrive Known Folder Move check. Changes nothing on this PC.
rem Results are shown here and saved to kfm-check-result.txt next to this file.
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& '%~dp0Test-OneDriveKfmReadiness.ps1' *>&1 | Out-String -Width 220 | Tee-Object -FilePath '%~dp0kfm-check-result.txt'"
echo.
echo Saved to: %~dp0kfm-check-result.txt
pause
