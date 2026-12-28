

CREATE NOCASE INDEX IF NOT EXISTS "BinIndex" ON "Inventory" ("Bin","Description") COMPRESS FULL;
CREATE NOCASE INDEX IF NOT EXISTS "VendorIndex" ON "Inventory" ("Vendor","Description","Code") COMPRESS FULL;
