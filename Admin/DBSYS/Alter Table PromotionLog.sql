/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "PromotionLog"
(
   "Number" VARCHAR(10),
   "Stamp" TIMESTAMP,
   "Station" VARCHAR(20),
   "User" VARCHAR(20),
   "Remaining" INTEGER,
   "Invoice" INTEGER,
   "Basket" MONEY,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "NumberIndex" ON "PromotionLog" ("Number");
