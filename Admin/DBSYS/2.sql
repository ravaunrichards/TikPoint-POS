/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "DeliveryDetail"
(
   "Count" AUTOINC,
   "DeliveryNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "Description" VARCHAR(100),
   "UOM" VARCHAR(10),
   "Quantity" FLOAT,
   "QuantiyOnInvoice" FLOAT,
   "QuantiyRemain" FLOAT,
   "QuantiyDelivered" FLOAT,
   "InvoiceNumber" INTEGER,
   "QuantityOnInvoice" FLOAT,
   "QuantityRemain" FLOAT,
   "QuantityDelivered" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "DeliveryNumberIndex" ON "DeliveryDetail" ("DeliveryNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "ItemCodeIndex" ON "DeliveryDetail" ("DeliveryNumber","RecordID","ItemCode");
