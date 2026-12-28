/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "CustomerCharge"
(
   "Count" AUTOINC,
   "InvoiceNumber" INTEGER,
   "InvoiceDateTime" TIMESTAMP,
   "Completed" BOOLEAN,
   "Outstanding" MONEY,
   "InvoiceTotal" MONEY,
   "CustomerCode" VARCHAR(10),
   "User" VARCHAR(20),
   "Station" VARCHAR(20),
   "Paid" MONEY,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE INDEX IF NOT EXISTS "CustomerCodeIndex" ON "CustomerCharge" ("CustomerCode");
CREATE UNIQUE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "CustomerCharge" ("InvoiceNumber");
