@echo off
chcp 65001 >nul
title Kiem tra API portal TNUT
cd /d "%~dp0"
node tools\probe-portal.mjs
echo.
echo (Cua so se giu nguyen. Ban co the dong sau khi xem ket qua.)
pause
