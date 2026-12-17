@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

rem 项目路径去掉结尾反斜杠（"C:\path\" 会破坏命令行引号解析）
set "PROJ=%~dp0"
if "%PROJ:~-1%"=="\" set "PROJ=%PROJ:~0,-1%"

rem 优先用带控制台的 Godot，闪退时能看到错误信息
set "GODOT=%~dp0..\tools\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" set "GODOT=%~dp0..\tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo [ERROR] 找不到 Godot 运行时：
  echo    %~dp0..\tools\Godot_v4.7.2-stable_win64.exe
  echo 请保持 tools 文件夹与游戏目录的相对位置。
  pause
  exit /b 1
)

rem 把用户数据写到游戏目录内，避免 AppData 无权限或中文路径写不进去
set "APPDATA=%~dp0game-data\Roaming"
set "LOCALAPPDATA=%~dp0game-data\Local"
if not exist "%APPDATA%" mkdir "%APPDATA%" 2>nul
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%" 2>nul
if exist "%~dp0game-data\Roaming\DafeiyuPVZ\logs\godot.log" del /q "%~dp0game-data\Roaming\DafeiyuPVZ\logs\godot.log" 2>nul

echo ============================================
echo   大肥鱼大战僵尸 (Godot)
echo   正在启动，请稍候...
echo   如果黑窗口一闪而过又退回来，下面是错误信息
echo ============================================
echo.

"%GODOT%" --path "%PROJ%" %*

set "CODE=%ERRORLEVEL%"
echo.
echo --------------------------------------------
echo 游戏进程已退出（退出码 %CODE%）。
if exist "%~dp0game-data\Roaming\DafeiyuPVZ\logs\godot.log" (
  echo ---- 最后 30 行日志 ----
  powershell -NoProfile -Command "Get-Content '%~dp0game-data\Roaming\DafeiyuPVZ\logs\godot.log' -Tail 30" 2>nul
  echo ------------------------
)
echo 按任意键关闭本窗口。
pause >nul
endlocal
