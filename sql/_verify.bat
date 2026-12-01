@echo off
mysql -u root -p123456 ry-vue < "%~dp0_verify_trace.sql"
