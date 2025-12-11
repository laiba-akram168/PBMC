@echo off
echo ======================================
echo Setting up Doctor Verification (FREE)
echo No Cloud Functions billing required!
echo ======================================
echo.

cd Admin_panel

echo Step 1: Installing firebase-admin...
call npm install firebase-admin

echo.
echo Step 2: Environment file is already configured!
echo Location: Admin_panel\.env.local
echo.

echo Step 3: Testing the setup...
echo Starting Next.js dev server...
echo.
echo Once the server starts:
echo 1. Open admin panel in browser
echo 2. Approve a doctor
echo 3. Check if email is sent
echo.
echo Press Ctrl+C to stop the server when done testing
echo.
call npm run dev
