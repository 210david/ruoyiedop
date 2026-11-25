@echo off
chcp 65001 >nul
mysql -u root -p123456 --default-character-set=utf8mb4 ry-vue < "%~dp0..\enhancements\update_users_pinyin.sql"
echo ---DONE---
