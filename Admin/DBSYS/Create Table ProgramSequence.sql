/* SQL-92 Table Creation Script with DBISAM Extensions */

CREATE TABLE IF NOT EXISTS "ProgramSequence"
(
   "ReceiptNumberSequence" INTEGER,
   "QuotationNumberSequence" INTEGER,
   "InvoiceNumberSequence" INTEGER,
   "CustomerNumberSequence" INTEGER,
   "PurchaseNumberSequence" INTEGER,
   "LayawayNumberSequence" INTEGER,
   "ServiceNumberSequence" INTEGER,
   "PaymentNumberSequence" INTEGER,
   "GoodsReceiveNumberSequence" INTEGER,
   "GoodsReturnNumberSequence" INTEGER,
   "SupplierNumberSequence" INTEGER,
   "DeliveryNumberSequence" INTEGER,
   "HoldNumberSequence" INTEGER,
   "PaidOutNumberSequence" INTEGER,
   "ZeroOutNumberSequence" INTEGER,
   "AdjustmentNumberSequence" INTEGER,
   "SalesOutNumberSequence" INTEGER,
   "PayableNumberSequence" INTEGER,
   "CashTakeNumberSequence" INTEGER,
PRIMARY KEY ("RecordID") COMPRESS NONE
LOCALE CODE 0
ENCRYPTED WITH 'password'
USER MAJOR VERSION 1
);

