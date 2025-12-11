@echo off
echo ============================================
echo PBMC Notification Worker - Quick Start
echo ============================================
echo.

REM Check if .env file exists
if not exist .env (
    echo [!] .env file not found!
    echo.
    echo Please create a .env file with your email credentials:
    echo.
    echo 1. Copy .env.example to .env
    echo 2. Add your Gmail address and App Password
    echo.
    echo See NOTIFICATION_SETUP.md for detailed instructions
    echo.
    pause
    exit /b 1
)

echo [*] Starting notification worker...
echo [*] Press Ctrl+C to stop
echo.
echo Keep this window open to process notifications!
echo ============================================
echo.

node notification-worker.js
