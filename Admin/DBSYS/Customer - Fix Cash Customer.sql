UPDATE Customer

SET 

Name = 'CASH CUSTOMER', 


Address = 'CASH CUSTOMER', 
Balance = 0,
CreditLimit = 0,

   "LastPaymentDate" = NULL,
   "LastPaymentAmount"  = NULL,
   "LastPaymentNumber"  = NULL,
   "LastInvoiceDate"  = NULL,
   "LastInvoiceAmount" = NULL,
   "LastInvoiceNumber" = NULL,

   "LastQuotationAmount" = NULL,
   "LastQuotationNumber"  = NULL,
   "LastQuotationDate"  = NULL,

   "ChargeOnly" = False,

   "Inactive" = False,
   "UseVoucher"  = False,
   "SwipeBarcode"  = NULL,


   "Grouping" = 'NON',
   "AcceptCheque"  = True

Where 

Code = 'CASH'