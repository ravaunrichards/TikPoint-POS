Alter TABLE Purchase
Add if not exists ApprovedDateTime TimeStamp,
Add if not exists ApprovedBy VarChar(20),
Add if not exists Approved Bool,