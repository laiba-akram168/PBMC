@echo off
echo ======================================
echo PBMC Doctor Verification Email Setup
echo ======================================
echo.

cd functions

echo Step 1: Checking if .env file exists...
if exist .env (
    echo .env file already exists
) else (
    echo Creating .env file from template...
    copy .env.example .env
    echo.
    echo IMPORTANT: Edit functions\.env file and add your Gmail credentials!
    echo.
    pause
)

echo.
echo Step 2: Installing dependencies...
call npm install

echo.
echo Step 3: Configuring Firebase Functions...
echo.
set /p EMAIL_USER="Enter your Gmail address: "
set /p EMAIL_PASS="Enter your Gmail App Password: "

echo.
echo Setting Firebase configuration...
call firebase functions:config:set email.user="%EMAIL_USER%" email.pass="%EMAIL_PASS%"

echo.
echo Step 4: Deploying Cloud Functions...
call firebase deploy --only functions:sendDoctorVerificationEmail

echo.
echo ======================================
echo Setup Complete!
echo ======================================
echo.
echo The doctor verification email function is now configured and deployed.
echo When an admin approves a doctor, they will automatically receive a verification email.
echo.
echo To view logs: firebase functions:log
echo To redeploy: firebase deploy --only functions
echo.
pause
