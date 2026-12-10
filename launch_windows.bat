@echo off
echo === Starting Guardian Protocol OpenVINO Server ===
start "OpenVINO AI Server" cmd /k "call .venv\Scripts\activate.bat && uvicorn ai_server.server:app --host 127.0.0.1 --port 8000"
timeout /t 3 /nobreak > nul

if exist "GuardianProtocol.exe" (
    start "" "GuardianProtocol.exe"
) else (
    echo Open Godot 4 on Windows and run the project in .\game\ (or export GuardianProtocol.exe to this folder).
)
