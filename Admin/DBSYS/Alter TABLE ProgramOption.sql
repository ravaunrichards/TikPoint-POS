Alter TABLE ProgramOption
Add if not exists RunPromotions Boolean,
Add if not exists SalesOutNumberSequence Integer,
Add if not exists PayableNumberSequence Integer,
Add if not exists PrescriptionFormColour1 LargeInt,
Add if not exists PrescriptionFormColour2 LargeInt,
Add if not exists KeepDefaultCustomerTransactionHistory Bool,
Add if not exists UseInventoryAverageCost Bool,
Add if not exists PreventNegativeInventoryQuantity Bool,
Add if not exists SMTPHost VARCHAR(50),
Add if not exists SMTPPort Integer,
Add if not exists SMTPUsername VarChar(50),
Add if not exists SMTPPassword VarChar(50),
Add if not exists SendSupportEmail Bool,
Add if not exists SendEmail Bool,
Add if not exists SendSalesEmail Bool,
Add if not exists EmailSupportTo Memo,
Add if not exists EmailSupportCC Memo,
Add if not exists EmailSupportBCC Memo,
Add if not exists EmailTo Memo,
Add if not exists EmailCC Memo,
Add if not exists EmailBCC Memo,
Add if not exists ConvertionRate Float,
Add if not exists MainFormPicture2On Bool,
Add if not exists MainFormPicture2 Graphic,
REDEFINE DefaultQuotationMemo Memo,

Add if not exists PreventSellingZeroQuantity Bool,

Add if not exists DefaultDeliveryMemo Memo,
Add if not exists DefaultDeliveryCustomerCode VarChar(50),
Add if not exists DefaultDeliveryCustomer VarChar(50),
Add if not exists DefaultDeliveryAddress1 VarChar(50),
Add if not exists DefaultDeliveryAddress2 VarChar(50),
Add if not exists DefaultDeliveryTelephone VarChar(50),


Add if not exists InvoiceItemAddtionPresetValue1 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue2 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue3 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue4 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue5 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue6 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue7 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue8 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue9 VarChar(50),
Add if not exists InvoiceItemAddtionPresetValue10 VarChar(50),

Add if not exists InvoiceItemAddtionPresetButton1 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton2 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton3 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton4 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton5 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton6 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton7 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton8 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton9 VarChar(50),
Add if not exists InvoiceItemAddtionPresetButton10 VarChar(50),

Add if not exists UseNoPrintButton Bool,
Add if not exists PreventZeroQuantity Bool,
Add if not exists PriceBreakMarkUpMode Bool,

Add if not exists CashTakeNumberSequence Integer,

Add if not exists TCPHost VARCHAR(100),
Add if not exists TCPPort Integer,


Add if not exists PreventSellingZeroPrice Bool,
Add if not exists HideInactiveItems Bool,
Add if not exists SMTPSecureLogin Bool,
Add if not exists PreventSellingZeroPrice Bool,



Add if not exists CustomBarcodeEnabled Bool,
Add if not exists CustomBarcodeLength Integer,
Add if not exists CustomBarcodePrefix VARCHAR(10),
Add if not exists CustomBarcodePrefixLength Integer,
Add if not exists CustomBarcodeSKUPosition Integer,
Add if not exists CustomBarcodeSKULength Integer,
Add if not exists CustomBarcodeWeightPosition Integer,
Add if not exists CustomBarcodeWeightLength Integer,
Add if not exists CustomBarcodeWeightDivider Integer,

Add if not exists BulletinBoardFile VARCHAR(300),

Add if not exists UseCustomerVoucher Bool,
Add if not exists CustomerVoucherCode VARCHAR(10),
Add if not exists CustomerVoucherLimit Integer,
Add if not exists AvailableEmailAddresses Memo, 

Add if not exists OrderNumberSequence Integer,

Add if not exists EmailReplyTo VARCHAR(100),
Add if not exists EmailFrom VARCHAR(100),

Add if not exists DefaultCustomerGroup VARCHAR(10),
Add if not exists CustomerNumberPrefix VARCHAR(10),

Add if not exists PopupInventoryItemNotes Bool,
Add if not exists InventoryBinShelf Memo,

Add if not exists MaximumLineDiscountPercentLevelOne Float,
Add if not exists MaximumLineDiscountPercentLevelTwo Float,
Add if not exists MaximumLineDiscountPercentLevelThree Float,

Add if not exists SendInvoiceEmail Bool,
Add if not exists SendInventoryEmail Bool,
Add if not exists SendSalesEmail Bool,
Add if not exists SendBackupEmail Bool,
Add if not exists SendInvoiceEmail Bool,
Add if not exists SendQuotationEmail Bool,

Add if not exists SendVendorEmail Bool,
Add if not exists SendCustomerEmail Bool,
Add if not exists SendPurchaseEmail Bool,

Add if not exists DefaultInventoryBin VARCHAR(10),
Add if not exists InventoryMiscBin VARCHAR(10),

Add if not exists ControlReadOnlyColour LargeInt,
Add if not exists InventorySellingPriceReadOnly Bool,

-- 2019-21-07 v4275 

Add if not exists SendCustomerPaymentEmail  Bool,
Add if not exists SendCustomerCreatedEmail  Bool,
Add if not exists SendInvoiceVoidedEmail Bool,
Add if not exists SendInvoiceReturnedEmail  Bool,
Add if not exists SendInvoiceChargedOnAccountEmail Bool,
Add if not exists SendInvoiceReprintedEmail Bool,
Add if not exists SendPacklistReprintedEmail  Bool,
Add if not exists EmailHeadQuarters VARCHAR(100),
Add if not exists EmailWarehouse VARCHAR(100),

-- 2019-11-06 v4327 

Add if not exists QuotationGridShowSellingPrice Bool,

-- 2020-02-23 v4373 

Add if not exists AutomotiveBusiness Bool,

-- 2020-03-06 v4392 

Add if not exists SendInventoryTransferEmail Bool,

-- 2020-03-06 v4400

Add if not exists SubNag Bool,
Add if not exists SubStamp TimeStamp,
Add if not exists SubDays Integer,

-- 2020-04-10 v4410

Add if not exists InventoryRoundSellingPrice Bool,