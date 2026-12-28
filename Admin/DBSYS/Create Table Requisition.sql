/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Requisition"
(
   "RequisitionNumber" INTEGER,
   "DateTime" TIMESTAMP,
   "Station" VARCHAR(20),
   "DiscountPercent" FLOAT,
   "Discount" MONEY,
   "Tax" MONEY,
   "TaxPercent" FLOAT,
   "SubTotal" MONEY,
   "Total" MONEY,
   "NetTotal" MONEY,
   "PaymentMethod" VARCHAR(50),
   "Memo" MEMO,
   "SalesPerson" VARCHAR(50),
   "Completed" BOOLEAN,
   "Recieved" BOOLEAN,
   "OverallQuantityOrdered" FLOAT,
   "OverallQuantityReceived" FLOAT,
   "OverallQuantityDue" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "RequisitionNumberIndex" ON "Requisition" ("RequisitionNumber") COMPRESS FULL;
