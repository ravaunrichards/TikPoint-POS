/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "RequisitionDetail"
(
   "Count" AUTOINC,
   "RequisitionNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "VendorCode" VARCHAR(10),
   "VendorName" VARCHAR(50),
   "Description" VARCHAR(100),
   "QuantityToPurchase" INTEGER,
   "QuantityOnHand" INTEGER,
   "QuantityDue" INTEGER,
   "UOM" VARCHAR(10),
   "UnitCost" MONEY,
   "ExtendedCost" MONEY,
   "Taxable" BOOLEAN,
   "TaxRate" FLOAT,
   "Tax" MONEY,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "RequisitionNumberIndex" ON "RequisitionDetail" ("RequisitionNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "VendorIndex" ON "RequisitionDetail" ("VendorCode") COMPRESS FULL;
