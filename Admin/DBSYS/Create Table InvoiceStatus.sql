/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "InvoiceStatus"
(
   "InvoiceNumber" INTEGER,
   "InvoiceDateTime" TIMESTAMP,
   "CustomerCode" VARCHAR(10),
   "PaidInFull" BOOLEAN,
   "DoorViewed" BOOLEAN,
   "Paid" MONEY,
   "Unpaid" MONEY,
   "PartialDelivery" BOOLEAN,
   "FullDelivery" BOOLEAN,
   "Total" MONEY,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'love'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "InvoiceNumberIndex" ON "InvoiceStatus" ("InvoiceNumber") COMPRESS FULL;
