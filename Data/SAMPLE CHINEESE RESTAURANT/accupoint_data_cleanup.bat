echo off
cls
echo AccuPoint Data Folder Cleanup Tool
echo ==================================
echo This will remove all unwanted files from data folder.
 
pause

del *.dbk
del *.ibk
del *.bbk
del 00*.*
attrib -h *.lck
del *.lck
echo Cleanup is completed.
pause