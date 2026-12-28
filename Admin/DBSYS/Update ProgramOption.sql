UPDATE ProgramOption
SET TCPHost = 'securebackupgrid.serveftp.net',

SMTPHost = 'mail.smtp2go.com',
SMTPPort = 2525,
SMTPUsername  = 'accupoint',
SMTPPassword = 'pointaccu',
EmailSupportTo = 'kimowaugh@gmail.com',

SendInvoiceEmail = True,
SendInventoryEmail = False,
SendSalesEmail = False,
SendBackupEmail = True,
SendSupportEmail = True,
SendQuotationEmail = True,
SendVendorEmail = True,
SendCustomerEmail = True,
SendPurchaseEmail = True,

ControlReadOnlyColour = 14024703,
InventorySellingPriceReadOnly = False,

-- 2019-11-06 v4327 

QuotationGridShowSellingPrice = False,

-- 2020-04-10 v4410 

InventoryRoundSellingPrice = True