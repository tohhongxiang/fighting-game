@echo off
for /d %%d in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%f in ("%%d\Godot_v*_win64.exe") do start "" "%%f" --path "%~dp0game"
