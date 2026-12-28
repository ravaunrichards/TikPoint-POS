echo off
cls
echo Version 1.0 (2021-02-07)

color 3 
echo  _____             _____     _     _      _____ _____ _____ 
echo ณ  _  ณ---.---.-.-ณ  _  ณ---ณ_ณ---ณ ณ_   ณ  _  ณ  _  ณ  _  ณ
echo ณ  ณ  ณ  _ณ  _ณ ณ ณ  ณ  ณ _ ณ ณ   ณ  _ณ  ณ  ณ  ณ  ณ  ณ  ณ__ณ
echo ณ. _  ณ___ณ___ณ___ณ. ___ณ___ณ_ณ_ณ_ณ___ณ  ณ. ___ณ. ณ  ณ___  ณ
echo ณ:.ณ:.ณ           ณ:.ณ                   ณ:.ณ  ณ:.   ณ:.   ณ
echo `-- --'           `--'                   `--'  `-----`-----'
echo. 
echo.
echo       Copyright (C) Kimo Waugh. All Rights Reserved.     
echo. 
echo.
echo. 
color 3  
echo ษอออออออออออออออออออออออออออออออออออออออออออออออออออออออออป
echo บ           AccuPoint Folder Sharing Tool v1.0            บ
echo ศอออออออออออออออออออออออออออออออออออออออออออออออออออออออออผ
echo. 
echo. 

echo 

echo This share the Data and Update folderand list their content.

Timeout 5
echo 

net share AccuPointData="C:\Program Files (x86)\AccuPoint\Data" /grant:Everyone,full  /unlimited

Timeout 2
echo 

dir \\127.0.0.1\AccuPointData

Timeout 2
echo 

net share AccuPointUpdate="C:\Program Files (x86)\AccuPoint\Update" /grant:Everyone,full  /unlimited

Timeout 2
echo 

dir \\127.0.0.1\AccuPointUpdate

Timeout 2
echo 

 

echo.
echo.
echo ษอออออออออออออออออออออออออออออออออออออออออออออออออออออออออป
echo บ          AccuPoint Folder Sharing is completed.         บ
echo ศอออออออออออออออออออออออออออออออออออออออออออออออออออออออออผ
echo.


Timeout 1
echo 
Timeout 1
echo 
Timeout 1
echo 
Timeout 1
echo 
Timeout 1