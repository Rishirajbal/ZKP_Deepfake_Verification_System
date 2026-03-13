@echo off
setlocal
cd /d "%~dp0"

echo ===================================================
echo   DeepFake Feature Extraction - Startup Script
echo ===================================================

if not exist venv (
    echo Creating virtual environment...
    python -m venv venv
)

echo Activating virtual environment...
call venv\Scripts\activate

echo Installing requirements...
pip install -r requirements.txt

echo.
echo Starting Flask Server...
echo The application will be available at http://127.0.0.1:5000
echo.

start "" "http://127.0.0.1:5000"

python app.py

pause
