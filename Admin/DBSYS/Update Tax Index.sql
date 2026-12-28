/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "Tax"
(
   "Code" VARCHAR(10),
   "Description" VARCHAR(50),
   "Rate" FLOAT,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

DROP INDEX IF EXISTS Tax.CodeIndex ;
CREATE UNIQUE INDEX IF NOT EXISTS "CodeIndex" ON "Tax" ("Code");
CREATE INDEX IF NOT EXISTS "DescriptionIndex" ON "Tax" ("Description");
