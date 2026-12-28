/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Purchase"
(
   "PurchaseNumber" INTEGER,
   "Type" VARCHAR(20),
   "Code" VARCHAR(10),
   "Name" VARCHAR(50),
   "Company" VARCHAR(10),
   "Address" MEMO,
   "Telephone" VARCHAR(50),
   "DateTime" TIMESTAMP,
   "Station" VARCHAR(20),
   "FOB" VARCHAR(50),
   "ShipVIA" VARCHAR(50),
   "Terms" VARCHAR(50),
   "Contact" VARCHAR(50),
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

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "PurchaseNumberIndex" ON "Purchase" ("PurchaseNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SupplierNameIndex" ON "Purchase" ("Name") COMPRESS FULL;
