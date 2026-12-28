/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "CustomerVoucher"
(
   "Count" AUTOINC,
   "CustomerName" VARCHAR(40),
   "CustomerCode" VARCHAR(10),
   "DateTime" TIMESTAMP,
   "TransactionNumber" VARCHAR(10),
   "User" VARCHAR(20),
   "Station" VARCHAR(20),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "DateTimeIndex" ON "CustomerVoucher" ("DateTime");
CREATE NOCASE INDEX IF NOT EXISTS "CustomerCodeIndex" ON "CustomerVoucher" ("CustomerCode","CustomerName");
CREATE NOCASE INDEX IF NOT EXISTS "CustomerNameIndex" ON "CustomerVoucher" ("CustomerName","CustomerCode");
