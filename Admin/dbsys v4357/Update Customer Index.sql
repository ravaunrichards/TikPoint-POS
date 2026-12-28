/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Customer"
(
   "Code" VARCHAR(10) CHARCASE UPPER,
   "Name" VARCHAR(100),
   "Company" VARCHAR(100),
   "Address" MEMO,
   "Telephone" VARCHAR(30),
   "Mobile" VARCHAR(30),
   "Fax" VARCHAR(30),
   "Email" VARCHAR(50),
   "PriceLevel" VARCHAR(10),
   "Balance" MONEY,
   "CreditLimit" MONEY,
   "Comment" MEMO,
   "YeartoDate" MONEY,
   "LastPaymentDate" DATE,
   "LastPaymentAmount" MONEY,
   "LastPaymentNumber" INTEGER,
   "LastInvoiceDate" TIMESTAMP,
   "LastInvoiceAmount" MONEY,
   "LastInvoiceNumber" INTEGER,
   "AcceptCheque" BOOLEAN,
   "LastQuotationAmount" MONEY,
   "LastQuotationNumber" INTEGER,
   "LastQuotationDate" TIMESTAMP,
   "Discount" FLOAT MIN 0 MAX 100,
   "Contact" VARCHAR(100),
   "ChargeOnly" BOOLEAN,
   "Inactive" BOOLEAN,
   "UseVoucher" BOOLEAN,
   "SwipeBarcode" VARCHAR(400),
   "VoucherCode" VARCHAR(10),
   "VoucherWaitTime" FLOAT,
   "SalesToDate" MONEY,
   "MonthToDate" MONEY,
   "WeekToDate" MONEY,
   "LastVoucherTransaction" INTEGER,
   "LastVoucherDate" TIMESTAMP,
   "Group" VARCHAR(10),
NOCASE PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "Customer" ("Name") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SwipeBarcodeIndex" ON "Customer" ("SwipeBarcode") COMPRESS FULL;
CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "Customer" ("Code") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "GroupIndex" ON "Customer" ("Grouping","Name") COMPRESS FULL;
