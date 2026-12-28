/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "InventoryBin"
(
   "Code" VARCHAR(10),
   "Description" VARCHAR(50),
   "PrintPackList1" BOOLEAN,
   "PrintPackList2" BOOLEAN,
   "PrintPackList3" BOOLEAN,
   "PrintPackList4" BOOLEAN,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "InventoryBin" ("Code","Description") COMPRESS FULL;
