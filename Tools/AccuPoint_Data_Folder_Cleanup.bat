echo off
cls
echo Version 1.3 (2021-02-07)

color 2 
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
color 2  
echo ษอออออออออออออออออออออออออออออออออออออออออออออออออออออออออป
echo บ       AccuPoint POS Data Folder Cleanup Tool v1.3       บ
echo ศอออออออออออออออออออออออออออออออออออออออออออออออออออออออออผ
echo. 
echo. 


echo 

echo This will remove all unwanted files from data folder.
 
Timeout 5
echo 

del *.dbk
del *.ibk
del *.bbk
del 00*.*
attrib -h *.lck
del *.lck


echo.
echo.
echo ษอออออออออออออออออออออออออออออออออออออออออออออออออออออออออป
echo บ           Data Folder Cleanup is completed.             บ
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
