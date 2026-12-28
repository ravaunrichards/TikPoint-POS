/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Promotion"
(
   "Number" AUTOINC,
   "Name" VARCHAR(100),
   "Description" VARCHAR(100),
   "DateStart" DATE,
   "DateStop" DATE,
   "TimeStart" TIME,
   "TimeStop" TIME,
   "OnMonday" BOOLEAN DEFAULT False,
   "OnTuesday" BOOLEAN DEFAULT False,
   "OnWednesday" BOOLEAN DEFAULT False,
   "OnThursday" BOOLEAN DEFAULT False,
   "OnFriday" BOOLEAN DEFAULT False,
   "OnSaturday" BOOLEAN DEFAULT False,
   "OnSunday" BOOLEAN DEFAULT False,
   "FrequencyInvoiceInterval" INTEGER,
   "FrequencyMinutesInterval" INTEGER,
   "FrequencyProbability" INTEGER DEFAULT 80 MIN 1 MAX 100,
   "MinimumBasket" MONEY DEFAULT 100,
   "MinimumItems" INTEGER DEFAULT 1,
   "NumberOfPrizes" INTEGER,
   "Prize1" VARCHAR(100),
   "Prize2" VARCHAR(100),
   "Prize Sonsor" VARCHAR(100),
   "Active" BOOLEAN DEFAULT False,
   "Expired" BOOLEAN DEFAULT False,
   "Depleted" BOOLEAN,
   "ReportFile" VARCHAR(200),
   "SoundFile" VARCHAR(200),
   "LastWinDateTime" TIMESTAMP,
   "LastWinInvoiceNumber" INTEGER,
   "LastWinCashier" VARCHAR(20),
   "LastWinStation" VARCHAR(20),
   "Memo" MEMO,
   "FinePrint" MEMO,
   "Log" MEMO,
   "IncludeItemQuantity" FLOAT,
   "IncludeItemCode" VARCHAR(10),
   "IncludeItemCheck" BOOLEAN,
PRIMARY KEY ("Number","Name") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);


CREATE TABLE IF NOT EXISTS "PromotionDetail"
(
   "Number" INTEGER,
   "ItemCode" VARCHAR(10),
   "ItemDescription" VARCHAR(10),
   "Quantity" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);


CREATE TABLE IF NOT EXISTS "PromotionLog"
(
   "Number" VARCHAR(10),
   "Stamp" TIMESTAMP,
   "Station" VARCHAR(20),
   "User" VARCHAR(20),
   "Remaining" INTEGER,
   "Invoice" INTEGER,
   "Basket" MONEY,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
USER MAJOR VERSION 1
);

CREATE NOCASE INDEX IF NOT EXISTS "NumberIndex" ON "PromotionLog" ("Number");
