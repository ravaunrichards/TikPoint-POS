Alter TABLE Inventory
Add if not exists LastModified TimeStamp, 
Add if not exists Added TimeStamp, 
Add if not exists LastCounted TimeStamp,
Add if not exists LastAdjusted TimeStamp,
Add if not exists LastModified TimeStamp,
Add if not exists LastCounted TimeStamp,
Add if not exists AverageCost Money,
Add if not exists ExpiryDate Date,
Add if not exists QuantityReorder Float,
Add if not exists Batch Varchar(10),
Add if not exists LastMarkup Float,
Add if not exists LastBasePrice Money,
Add if not exists LastSellingPrice Money,

Add if not exists CaseCost Money,
Add if not exists CaseCount float,
Add if not exists Tax Money,
Add if not exists CaseQuantityOnHand Float,
Add if not exists LastCaseCost Money,


Add if not exists AllowFractions Bool,
Add if not exists MaximumDiscount Float,

Add if not exists PopupNotes Bool,
Add if not exists Notes Memo,
Add if not exists DisableSending Bool,
Add if not exists LastUser Varchar(20),
Add if not exists ImagePath Varchar(100),

Add if not exists PrintPackList Bool,

-- 2019-11-06 v4370
Redefine Generic VarChar(100),


-- 2020-05-21 v4446
Add if not exists LastTransfer TimeStamp,

-- 2020-10-15 v4504
Redefine Code VarChar(20),

-- 2020-11-14 v4540
Add if not exists VendorCode VarChar(20),
Add if not exists ExternalKey VarChar(20),
Drop if exists Batch,  

-- 2020-12-10 v4560
Redefine Generic VarChar(150),