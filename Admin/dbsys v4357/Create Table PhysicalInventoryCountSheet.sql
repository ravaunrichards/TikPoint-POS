/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "PhysicalInventoryCountSheet"
(
   "CountSheetNumber" INTEGER,
   "Reference" VARCHAR(100),
   "DateTime" TIMESTAMP,
   "User" VARCHAR(20),
   "Station" VARCHAR(20),
   "CountDate" DATE,
   "CountTime" TIME,
   "TotalItemsCounted" INTEGER,
   "Completed" BOOLEAN,
   "Posted" BOOLEAN,
   "Store" VARCHAR(100),
   "Branch" VARCHAR(100),
   "Counter" VARCHAR(100),
   "Manager" VARCHAR(100),
   "Approved" BOOLEAN,
   "ApprovedBy" VARCHAR(20),
   "ApprovedDateTime" TIMESTAMP,
NOCASE PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "ReferenceIndex" ON "PhysicalInventoryCountSheet" ("Reference","CountSheetNumber");
CREATE NOCASE INDEX IF NOT EXISTS "NumberIndex" ON "PhysicalInventoryCountSheet" ("CountSheetNumber","Reference");
