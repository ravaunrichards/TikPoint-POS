/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "GoodsReceive"
(
   "GoodsReceiveNumber" INTEGER,
   "PurchaseNumber" INTEGER,
   "Type" VARCHAR(20),
   "Code" VARCHAR(10),
   "Name" VARCHAR(50),
   "Company" VARCHAR(10),
   "Address" MEMO,
   "Telephone" VARCHAR(50),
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
   "Invoice" VARCHAR(10),
   "InvoiceDate" TIMESTAMP,
   "InvoiceTotal" MONEY,
   "Return" BOOLEAN,
   "ZeroRated" BOOLEAN,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "GoodsReceiveNumberIndex" ON "GoodsReceive" ("GoodsReceiveNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "GoodsReceive" ("Invoice") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "GoodsReceive" ("Name") COMPRESS FULL;
