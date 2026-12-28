/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "CustomerGroup"
(
   "Code" VARCHAR(20),
   "Description" VARCHAR(50),
   "Prefix" VARCHAR(10),
   "Suffix" VARCHAR(10),
   "TaxClass" BOOLEAN,
   "ZeroRated" BOOLEAN,
   "Comment" MEMO,
   "LineDiscount" FLOAT MIN 0 MAX 100,
   "GlobalDiscount" FLOAT,
NOCASE PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "CustomerGroup" ("Code") COMPRESS FULL;
