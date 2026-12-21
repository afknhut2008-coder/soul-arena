@echo off
chcp 65001 >nul
echo ====================================================
echo   DAY SOUL ARENA WEB LEN GITHUB DE CHIA SE ONLINE
echo ====================================================
set /p REPO_URL=Dan link GitHub repo (vd: https://github.com/tenban/soul-arena.git): 
if "%REPO_URL%"=="" exit /b 1
git remote remove origin 2>nul
git remote add origin %REPO_URL%
git push -u origin main
echo.
echo XONG! Vao GitHub -> Settings -> Pages -> Chon Branch 'main' / (root) de bat link choi Web!
pause
