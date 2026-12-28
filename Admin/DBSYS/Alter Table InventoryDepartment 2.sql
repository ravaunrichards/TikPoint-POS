Alter TABLE InventoryDepartment
Add if not exists PrintPackList1 Bool,
Add if not exists PrintPackList2 Bool,
Add if not exists PrintPackList3 Bool,
Add if not exists PrintPackList4 Bool,

Add if not exists MaximumDiscountPercent Float,

Add if not exists GlassItem Bool,
Add if not exists TileItem Bool,
Add if not exists RoofingItem Bool,

Add if not exists AllowFractions Bool,
Add if not exists PrintTags Bool,

--2019-07-16 v.4270
Add if not exists PetrolItem Bool,

-- 2020-10-15 v4504
Redefine Code VarChar(20),