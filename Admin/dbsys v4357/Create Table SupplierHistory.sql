/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "SupplierHistory"
(
   "Code" VARCHAR(10),
   "DateTime" TIMESTAMP,
   "InvoiceDateTime" TIMESTAMP,
   "TransactionType" VARCHAR(10),
   "PaymentMethod" VARCHAR(20),
   "TransactionNumber" INTEGER,
   "PreviousBalance" MONEY,
   "Amount" MONEY,
   "Balance" MONEY,
   "User" VARCHAR(20),
   "Station" VARCHAR(20),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "SupplierHistory" ("Code") COMPRESS FULL;
