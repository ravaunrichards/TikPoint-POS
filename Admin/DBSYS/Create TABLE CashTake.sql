/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "CashTake"
(
   "CashTakeNumber" INTEGER,
   "UserName" VARCHAR(20),
   "FullName" VARCHAR(20),
   "SalesPerson" VARCHAR(20),
   "DateTime" TIMESTAMP,
   "Memo" MEMO,
   "Station" VARCHAR(20),
   "Completed" BOOLEAN,
   "Printed" BOOLEAN,
   "Note5000Count" INTEGER,
   "Note1000Count" INTEGER,
   "Note500Count" INTEGER,
   "Note100Count" INTEGER,
   "Note50Count" INTEGER,
   "Note10000Count" INTEGER,
   "Note5000Total" MONEY,
   "Note1000Total" MONEY,
   "Note500Total" MONEY,
   "Note100Total" MONEY,
   "Note50Total" MONEY,
   "Note10000Total" MONEY,
   "Coins" MONEY,
   "Cards" MONEY,
   "Cheque" MONEY,
   "Other1" MONEY,
   "Other2" MONEY,
   "Total" MONEY,
   "TotalWords" MEMO,
NOCASE PRIMARY KEY ("CashTakeNumber") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'love'
USER MAJOR VERSION 1
);

