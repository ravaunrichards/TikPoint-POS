echo off
cls
echo AccuPoint POS SQL Copy Tool
echo ==================================
echo This will copy all the *SQL file to the DBSYS VIRGIN older.
 
pause

xcopy *.sql ..\DBSYS_VIRGIN  /y

echo Cleanup is completed.
pause