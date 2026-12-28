Alter TABLE AdjustmentDetail

Add if not exists Cost Money,
Add if not exists CostExt Money,



Add if not exists   "UOM" VARCHAR(10),
Add if not exists   "Unit" VARCHAR(10),
Add if not exists   "UOMQuantityOnHand" FLOAT,
Add if not exists   "UOMQuantityAdjusted" FLOAT,
Add if not exists   "UOMQuantityRemain" FLOAT,
Add if not exists   "UOMCost" MONEY,
Add if not exists   "Posted" Bool,