/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "InventoryPrint"
(
   "Code" VARCHAR(10),
   "Description" VARCHAR(50),
   "UnitOfMeasure" VARCHAR(10),
   "Price" MONEY,
   "ThreePrice" MONEY,
   "CasePrice" MONEY,
   "CaseCount" FLOAT,
   "CaseUnitOfMeasure" VARCHAR(10),
   "ShowThreePrice" BOOLEAN,
   "ShowCasePrice" BOOLEAN,
   "UPC" VARCHAR(20),
   "Base" MONEY,
   "ThreeBase" MONEY,
   "Cost" MONEY,
   "QuantityOnHand" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

