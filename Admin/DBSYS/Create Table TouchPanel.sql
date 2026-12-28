/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "TouchPanel"
(
   "TouchButton1" VARCHAR(30),
   "TouchButton2" VARCHAR(30),
   "TouchButtonCode1" VARCHAR(10),
   "TouchButtonCode2" VARCHAR(10),


PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

