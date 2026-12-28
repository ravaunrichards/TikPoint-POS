Alter TABLE CustomerVoucher

Add if not exists "VoucherValue" MONEY,
Add if not exists "VoucherCode" Varchar(10),
Add if not exists "CustomerGroup" Varchar(10),
Add if not exists "CustomerGroupName" Varchar(50),
Add if not exists "VoucherDescription" VarChar(50),