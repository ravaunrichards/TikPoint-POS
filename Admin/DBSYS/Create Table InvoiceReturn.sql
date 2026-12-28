/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "InvoiceReturn"
(
   "Count" AUTOINC,
   "InvoiceNumber" INTEGER,
   "ItemCode" VARCHAR(20),
   "Description" VARCHAR(50),
   "UOM" VARCHAR(10),
   "UOMQuantity" FLOAT,
   "UOMUnitPrice" MONEY,
   "Quantity" FLOAT,
   "UnitPrice" MONEY,
   "ExtendedPrice" MONEY,
   "DescriptionDetail" MEMO,
   "Taxable" BOOLEAN,
   "TaxRate" FLOAT,
   "Tax" MONEY,
   "FinalPrice" MONEY,
   "DiscountPercent" FLOAT,
   "DiscountAmount" MONEY,
   "UnitCost" MONEY,
   "Department" VARCHAR(10),
   "Bin" VARCHAR(10),
   "ReturnNumber" INTEGER,
   "ReturnDateTIme" TIMESTAMP,
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "InvoiceReturn" ("InvoiceNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "ItemCodeIndex" ON "InvoiceReturn" ("InvoiceNumber","Count","ItemCode") COMPRESS FULL;
