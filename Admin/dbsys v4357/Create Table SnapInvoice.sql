/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "SnapInvoice"
(
   "SnapInvoiceNumber" INTEGER,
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
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "SnapInvoiceNumberIndex" ON "SnapInvoice" ("SnapInvoiceNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SalesPersonIndex" ON "SnapInvoice" ("SalesPerson") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "PaymentTypeIndex" ON "SnapInvoice" ("CashPayment","DebitCardPayment","CreditCardPayment","ChequePayment","ChargePayment") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "SnapInvoice" ("Name") COMPRESS FULL;

CREATE TABLE IF NOT EXISTS "SnapInvoiceDetail"
(
   "Count" AUTOINC,
   "SnapInvoiceNumber" INTEGER,
   "ItemCode" VARCHAR(10),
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
   "QtyAvailable" FLOAT,
   "QtyDelivered" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "SnapInvoiceNumberIndex" ON "SnapInvoiceDetail" ("SnapInvoiceNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "ItemCodeIndex" ON "SnapInvoiceDetail" ("SnapInvoiceNumber","Count","ItemCode") COMPRESS FULL;
