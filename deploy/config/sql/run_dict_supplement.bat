@echo off
mysql -u root -p123456 ry-vue --default-character-set=utf8mb4 -e "source %~dp0mms_dict_supplement.sql"
echo EXIT_CODE: %ERRORLEVEL%
