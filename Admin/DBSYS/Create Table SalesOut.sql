/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "SalesOut"
(
   "SalesOutNumber" INTEGER,
   "DateTime" TIMESTAMP,
   "LastRunDateTime" TIMESTAMP,
   "FromDateTime" TIMESTAMP,
   "ToDateTime" TIMESTAMP,
   "Comment" MEMO,
   "SalesPerson" VARCHAR(50),
   "Station" VARCHAR(50),
   "SalesTotal" MONEY,
   "ReturnTotal" MONEY,
   "PaidOutTotal" MONEY,
   "PaidInTotal" MONEY,
   "GrandTotal" MONEY,
   "CashTotal" MONEY,
   "DebitCardTotal" MONEY,
   "CreditCardTotal" MONEY,
   "ChequeTotal" MONEY,
   "ChangeTotal" MONEY,
   "ChargeTotal" MONEY,
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "SalesOutNumberIndex" ON "SalesOut" ("SalesOutNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SalesPersonIndex" ON "SalesOut" ("SalesPerson");
CREATE NOCASE INDEX IF NOT EXISTS "StationIndex" ON "SalesOut" ("Station");
