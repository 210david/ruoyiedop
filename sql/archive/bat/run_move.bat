@echo off
chcp 65001 >nul
mysql -u root -p123456 --default-character-set=utf8mb4 ry-vue < "%~dp0..\enhancements\move_admin.sql"
echo ---DONE---
