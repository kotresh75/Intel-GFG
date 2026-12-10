@echo off
echo === Guardian Protocol: Windows OpenVINO Setup ===
python -m venv .venv
call .venv\Scripts\activate.bat
pip install --upgrade pip
pip install openvino fastapi "uvicorn[standard]" numpy onnx
python ai_server\build_models.py
echo.
echo Setup complete! Run launch_windows.bat to start the OpenVINO server and game.
pause
