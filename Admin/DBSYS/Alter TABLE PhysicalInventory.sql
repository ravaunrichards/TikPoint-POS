Alter TABLE PhysicalInventory
Add if not exists UnitCost Money,
Add if not exists Bin VarChar(50),
REDEFINE COLUMN Comments varchar(400)