/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "UserAccess"
(
   "User" VARCHAR(20),
   "Station" VARCHAR(20),
   "DateTime" TIMESTAMP,
   "Log" VARCHAR(100),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'love'
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "UserIndex" ON "UserAccess" ("User") COMPRESS FULL;
