/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Payable"
(
   "PayableNumber" INTEGER,
   "Code" VARCHAR(10),
   "Name" VARCHAR(50),
   "Company" VARCHAR(50),
   "Address" MEMO,
   "Telephone" VARCHAR(30),
   "DateTime" TIMESTAMP,
   "Memo" MEMO,
   "SalesPerson" VARCHAR(20),
   "Station" VARCHAR(30),
   "Completed" BOOLEAN,
   "Printed" BOOLEAN,
   "CashPayment" MONEY,
   "ChequePayment" MONEY,
   "DebitCardPayment" MONEY,
   "CreditCardPayment" MONEY,
   "PaymentTotal" MONEY,
   "PaymentTotalString" MEMO,
   "PaymentType" VARCHAR(20),
   "CreditCardType" VARCHAR(20),
   "ChequeNumber" VARCHAR(20),
   "PreviousBalance" MONEY,
   "NewBalance" MONEY,
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'rx'
USER MAJOR VERSION 1
);

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "PayableNumberIndex" ON "Payable" ("PayableNumber") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "SalesPersonIndex" ON "Payable" ("SalesPerson");
