/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "HoldDetailSerial"
(
   "HoldNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "SerialNumber" VARCHAR(30),
   "Count" AUTOINC,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "HoldNumberIndex" ON "HoldDetailSerial" ("HoldNumber","ItemCode") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SerialNumberIndex" ON "HoldDetailSerial" ("SerialNumber") COMPRESS FULL;
