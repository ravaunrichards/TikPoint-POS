/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "PhysicalInventoryCountSheetDetail"
(
   "Count" AUTOINC,
   "CountSheetNumber" INTEGER,
   "Reference" VARCHAR(100),
   "ItemCode" VARCHAR(10),
   "Description" VARCHAR(50),
   "Department" VARCHAR(10),
   "UOM" VARCHAR(10),
   "SingleUOM" VARCHAR(10),
   "UOMFactor" FLOAT,
   "SingleCounted" FLOAT,
   "UOMCounted" FLOAT,
   "Location" VARCHAR(20),
   "Comment" VARCHAR(50),
   "Status" VARCHAR(20),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE INDEX IF NOT EXISTS "NumberIndex" ON "PhysicalInventoryCountSheetDetail" ("CountSheetNumber","Description","Count");
CREATE INDEX IF NOT EXISTS "SequenceIndex" ON "PhysicalInventoryCountSheetDetail" ("CountSheetNumber","Count");
CREATE INDEX IF NOT EXISTS "ItemNumberIndex" ON "PhysicalInventoryCountSheetDetail" ("CountSheetNumber","ItemCode","Count");
