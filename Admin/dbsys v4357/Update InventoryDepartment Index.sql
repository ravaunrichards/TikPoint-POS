
Drop INDEX if exists InventoryDepartment.CodeIndex;

CREATE UNIQUE NOCASE INDEX IF NOT EXISTS "CodeIndex" ON "InventoryDepartment" ("Code");