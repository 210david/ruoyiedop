@echo off
rem Silent mobile H5 dev server launcher (port 8099), detached process
cd /d E:\AIcode\EDOP\RuoYi\RuoYi-Vue3\ruoyi-mobile
call npm run dev >> E:\AIcode\EDOP\RuoYi\RuoYi-Vue3\mobile.log 2>&1
