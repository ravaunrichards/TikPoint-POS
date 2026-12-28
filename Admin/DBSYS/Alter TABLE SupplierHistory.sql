Alter TABLE SupplierHistory

Add if not exists         "InvoiceDateTime" TIMESTAMP,
Add if not exists         "InvoiceNumber" VarChar(20),

Add if not exists Notes Memo,
