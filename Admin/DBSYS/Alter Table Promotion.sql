Alter TABLE Promotion
Add if not exists "FinePrint" Memo,
Add if not exists "Log" Memo,

Add if not exists IncludeItemQuantity Float,
Add if not exists IncludeItemCode VarChar(10),
Add if not exists IncludeItemCheck Bool,

Add if not exists VoucherValuePercent Float,
Add if not exists VoucherExpireInDays Integer,