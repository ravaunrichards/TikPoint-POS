/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Station"
(
   "StationName" VARCHAR(50),
   "Status" VARCHAR(10),
   "LastUser" VARCHAR(30),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "StationNameIndex" ON "Station" ("StationName","Status") COMPRESS FULL;
