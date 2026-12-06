@echo off
REM 用法：run_gui.bat [图片文件夹] [端口]
set DIR=%~1
set PORT=%~2
if "%PORT%"=="" set PORT=7860
python -m image_tagger.app --dir "%DIR%" --port %PORT%
pause
