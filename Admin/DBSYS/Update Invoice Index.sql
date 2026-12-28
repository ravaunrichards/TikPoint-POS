/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Invoice"
(
   "InvoiceNumber" INTEGER,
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

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "Invoice" ("InvoiceNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SalesPersonIndex" ON "Invoice" ("SalesPerson") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "PaymentTypeIndex" ON "Invoice" ("CashPayment","DebitCardPayment","CreditCardPayment","ChequePayment","ChargePayment") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "Invoice" ("Name") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "CompanyIndex" ON "Invoice" ("Company") COMPRESS FULL;
