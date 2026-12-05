@echo off
setlocal
pushd "%~dp0" || exit /b 1
where flutter.bat >nul 2>&1 && goto native
where wsl.exe >nul 2>&1 || goto missing
wsl.exe -e sh -lc "command -v dart && command -v flutter" >nul 2>&1 || goto missing
echo Using Flutter in WSL.
wsl.exe -e sh -lc "exec dart run.dart \"$@\"" greenfix %*
goto finished

:native
call dart.bat run.dart %*
goto finished

:missing
echo Install Flutter and add its bin directory to PATH, then run this file again.
echo See README.md for setup.
pause
exit /b 1

:finished
set "result=%errorlevel%"
popd
if not "%result%"=="0" pause
exit /b %result%
