/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Delivery"
(
   "Count" AUTOINC,
   "DeliveryNumber" INTEGER,
   "Code" VARCHAR(10),
   "Name" VARCHAR(50),
   "Company" VARCHAR(10),
   "Address" MEMO,
   "Telephone" VARCHAR(50),
   "DateTime" TIMESTAMP,
   "Memo" MEMO,
   "Note" MEMO,
   "SalesPerson" VARCHAR(50),
   "Station" VARCHAR(50),
   "Completed" BOOLEAN,
   "Printed" BOOLEAN,
   "InvoiceTotal" MONEY,
   "InvoiceUser" VARCHAR(30),
   "InvoiceDateTime" TIMESTAMP,
   "InvoiceITEMS" INTEGER,
   "InvoiceNumber" INTEGER,
   "Driver" VARCHAR(20),
   "Truck" VARCHAR(20),
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "DeliveryNumberIndex" ON "Delivery" ("DeliveryNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SalesPersonIndex" ON "Delivery" ("SalesPerson");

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
