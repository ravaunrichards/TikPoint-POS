Alter TABLE Customer
Add if not exists Discount Float,
Add if not exists Contact VarChar(50),
Add if not exists ChargeOnly Bool,
Add if not exists Inactive Bool,

Add if not exists UseVoucher Bool,
Add if not exists SwipeBarcode VarChar(400),

Add if not exists VoucherCode VARCHAR(10),
Add if not exists LastVoucherTransaction Integer,
Add if not exists LastVoucherDate TIMESTAMP,
Add if not exists VoucherWaitTime FLOAT,
Add if not exists SalesToDate MONEY,
Add if not exists MonthToDate MONEY,
Add if not exists WeekToDate MONEY,

Add if not exists Grouping VARCHAR(10),
Add if not exists Tag Bool,
Add if not exists ShowComment Bool,

Add if not exists Notes Memo,