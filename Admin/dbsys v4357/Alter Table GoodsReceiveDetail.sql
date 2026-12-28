Alter TABLE GoodsReceiveDetail

Redefine if exists"QuantityReceived" "Quantity",


Add if not exists   "UnitCost" MONEY,
Add if not exists   "Markup" FLOAT,
Add if not exists   "BasePrice" MONEY,
Add if not exists   "SellingPrice" MONEY,
Add if not exists   "ExtendedCost" MONEY,
Add if not exists   "Taxable" BOOLEAN,
Add if not exists   "TaxRate" FLOAT,
Add if not exists   "Tax" MONEY,
Add if not exists   "Batch" VARCHAR(10),
Add if not exists   "ExpiryDate" DATE,
Add if not exists   "DiscountPercent" FLOAT,
Add if not exists   "DiscountAmount" MONEY,
Add if not exists   "FinalCost" MONEY,

Add if not exists   "UOM" VARCHAR(10),
Add if not exists   "UOMQuantity" FLOAT,
Add if not exists   "UnitCost" MONEY,
Add if not exists   "UOMUnitCost" MONEY,

Add if not exists   "Posted" Boolean,
Add if not exists   "Department"  VARCHAR(10),
Add if not exists   "Department3"  VARCHAR(12),


-- 2019-11-24 v4333

Add if not exists   "DescriptionDetail" MEMO,

