/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Com"
(
   "Count" AUTOINC,
   "InvoiceNumber" INTEGER,
   "Detailer" VARCHAR(100),
   "StartDateTime" TIMESTAMP,
   "StopDateTime" TIMESTAMP,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "Com" ("InvoiceNumber");

CREATE TABLE IF NOT EXISTS "ComDetail"
(
   "Count" AUTOINC,
   "InvoiceNumber" INTEGER,
   "Service" VARCHAR(100),
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "ComDetail" ("InvoiceNumber");
