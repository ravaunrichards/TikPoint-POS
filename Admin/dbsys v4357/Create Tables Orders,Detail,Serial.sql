/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Order"
(
   "OrderNumber" INTEGER,
   "Type" VARCHAR(10),
   "Code" VARCHAR(10),
   "Name" VARCHAR(50),
   "Company" VARCHAR(50),
   "Address" MEMO,
   "Telephone" VARCHAR(20),
   "DateTime" TIMESTAMP,
   "Discount" MONEY,
   "DiscountPercent" FLOAT,
   "Tax" MONEY,
   "TaxPercent" FLOAT,
   "SubTotal" MONEY,
   "Total" MONEY,
   "NetTotal" MONEY,
   "Memo" MEMO,
   "SalesPerson" VARCHAR(20),
   "Station" VARCHAR(20),
   "Held" BOOLEAN,
   "Completed" BOOLEAN,
   "Printed" BOOLEAN,
   "CashPayment" MONEY,
   "ChequePayment" MONEY,
   "ChargePayment" MONEY,
   "DebitCardPayment" MONEY,
   "CreditCardPayment" MONEY,
   "PaymentTotal" MONEY,
   "PaymentType" VARCHAR(20),
   "Change" MONEY,
   "CreditCardType" VARCHAR(20),
   "ChequeNumber" VARCHAR(20),
   "Return" BOOLEAN,
   "Voided" BOOLEAN,
   "ZeroRated" BOOLEAN,
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "OrderNumberIndex" ON "Order" ("OrderNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "Order" ("Name") COMPRESS FULL;

CREATE TABLE IF NOT EXISTS "OrderDetail"
(
   "Count" AUTOINC,
   "OrderNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "Description" VARCHAR(70),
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
   "Department" VARCHAR(20),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "OrderNumberIndex" ON "OrderDetail" ("OrderNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "ItemCodeIndex" ON "OrderDetail" ("OrderNumber","RecordID","ItemCode");

CREATE TABLE IF NOT EXISTS "OrderDetailSerial"
(
   "OrderNumber" INTEGER,
   "ItemCode" VARCHAR(10),
   "SerialNumber" VARCHAR(30),
   "Count" AUTOINC,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "OrderNumberIndex" ON "OrderDetailSerial" ("OrderNumber","ItemCode") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SerialNumberIndex" ON "OrderDetailSerial" ("SerialNumber") COMPRESS FULL;
