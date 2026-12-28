/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Supplier"
(
   "Code" VARCHAR(10),
   "Name" VARCHAR(100),
   "Contact" VARCHAR(50),
   "Address" MEMO,
   "Telephone" VARCHAR(30),
   "Telephone2" VARCHAR(30),
   "Fax" VARCHAR(30),
   "Email" VARCHAR(30),
   "Website" VARCHAR(30),
   "Comment" MEMO,
   "LastPurchaseDate" TIMESTAMP,
   "LastPurchaseAmount" MONEY,
   "LastPurchaseNumber" INTEGER,
   "LastGoodsReceiveDate" TIMESTAMP,
   "LastGoodsReceiveAmount" MONEY,
   "LastGoodsReceiveNumber" INTEGER,
   "Balance" MONEY,
   "LastPaymentDate" TIMESTAMP,
   "LastPaymentAmount" MONEY,
   "LastPaymentNumber" INTEGER,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);


CREATE NOCASE INDEX IF NOT EXISTS "NameIndex" ON "Supplier" ("Name") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "BalanceIndex" ON "Supplier" ("Balance") COMPRESS FULL;
CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "Supplier" ("Code") COMPRESS FULL;
