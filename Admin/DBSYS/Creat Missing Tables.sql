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

CREATE TABLE IF NOT EXISTS "GoodsDelivered"
(
   "Count" AUTOINC,
   "GoodsDeliveredNumber" INTEGER,
   "InvoiceNumber" INTEGER,
   "InvoiceType" VARCHAR(10),
   "InvoiceCode" VARCHAR(10),
   "InvoiceName" VARCHAR(50),
   "CompanyInvoice" VARCHAR(50),
   "InvoiceAddress" MEMO,
   "InvoiceTelephone" VARCHAR(20),
   "InvoiceSubtotal" MONEY,
   "InvoiceTotal" MONEY,
   "InvoiceNetTotal" MONEY,
   "InvoiceMemo" MEMO,
   "InvoiceSalesPerson" VARCHAR(20),
   "InvoiceStation" VARCHAR(20),
   "TotalRemain" FLOAT,
NOCASE PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "GoodsDeliveredNumberIndex" ON "GoodsDelivered" ("GoodsDeliveredNumber","Count") COMPRESS FULL;

CREATE TABLE IF NOT EXISTS "GoodsDeliveredDetail"
(
   "Count" AUTOINC,
   "GoodsDeliveredNumber" INTEGER,
   "InvoiceNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "Description" VARCHAR(50),
   "UOM" VARCHAR(10),
   "UOMQuantity" FLOAT,
   "UOMUnitPrice" MONEY,
   "Quantity" FLOAT,
   "Department" VARCHAR(10),
   "Delivered" FLOAT,
   "Remain" FLOAT,
   "Available" FLOAT,
NOCASE PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "GoodsDeliveredDetail" ("InvoiceNumber") COMPRESS FULL;
CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "GoodsDeliveredNumberIndex" ON "GoodsDeliveredDetail" ("GoodsDeliveredNumber","Count") COMPRESS FULL;
