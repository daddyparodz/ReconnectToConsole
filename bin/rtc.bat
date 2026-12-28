@echo off
schtasks /run /tn rtc >nul 2>&1
if errorlevel 1 (
  echo Failed to start scheduled task 'rtc'.
  exit /b 1
)
echo Reconnect request accepted by Task Scheduler; actual console reconnect is not verified.
exit /b 0