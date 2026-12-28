/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "TouchPanelTab"
(
   "Tab1" VARCHAR(30),
   "Tab2" VARCHAR(30),
   "Tab3" VARCHAR(30),
   "Tab4" VARCHAR(30),
   "Tab5" VARCHAR(30),
   "Tab6" VARCHAR(30),
   "Tab7" VARCHAR(30),
   "Tab8" VARCHAR(30),
   "Tab9" VARCHAR(30),
   "Tab10" VARCHAR(30),
   "Tab11" VARCHAR(30),
   "Tab12" VARCHAR(30),
   "Tab13" VARCHAR(30),
   "Tab14" VARCHAR(30),
   "Tab15" VARCHAR(30),
   "Tab16" VARCHAR(30),

   "Tab1Show" BOOLEAN,
   "Tab2Show" BOOLEAN,
   "Tab3Show" BOOLEAN,
   "Tab4Show" BOOLEAN,
   "Tab5Show" BOOLEAN,
   "Tab6Show" BOOLEAN,
   "Tab7Show" BOOLEAN,
   "Tab8Show" BOOLEAN,
   "Tab9Show" BOOLEAN,
   "Tab10Show" BOOLEAN,
   "Tab11Show" BOOLEAN,
   "Tab12Show" BOOLEAN,
   "Tab13Show" BOOLEAN,
   "Tab14Show" BOOLEAN,
   "Tab15Show" BOOLEAN,
   "Tab16Show" BOOLEAN,

  
   "TouchButton" VARCHAR(30),
   "TouchButtonCode" VARCHAR(15),
PRIMARY KEY ("RecordID") COMPRESS FULL
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

