Alter TABLE UserGroup
Add if not exists InventoryItemDelete Bool,
Add if not exists CustomerDelete Bool,
Add if not exists SupplierDelete Bool,
Add if not exists PointOfSaleChargeInvoices Bool,
Add if not exists PointOfSaleDeleteLineItem Bool,
Add if not exists MainLogOff Bool,
Add if not exists OfflineMode Bool,
Add if not exists PointOfSaleCancelTransaction Bool,
Add if not exists PointOfSaleExitPointOfSale Bool,
Add if not exists CustomerAdd Bool,
Add if not exists SupplierAdd Bool,
Add if not exists InventoryItemAdd Bool,
Add if not exists CustomerSetCreditLimit Bool,
Add if not exists OfflineMode Bool,
Add if not exists OfflineSynchronize Bool,
Add if not exists OfflineMode Bool,
Add if not exists CashTake Bool,

Add if not exists SupplierProcessPayment Bool,
Add if not exists SupplierNewPayment Bool,
Add if not exists CustomerProcessPayment Bool,
Add if not exists CustomerNewPayment Bool,


Add if not exists DeliverySave Bool,
Add if not exists DeliveryNew Bool,
Add if not exists DeliveryModify Bool,
Add if not exists DeliveryPrint Bool,
Add if not exists DeliveryRePrint Bool,
Add if not exists DeliveryDelete Bool,
Add if not exists MainDelivery Bool,
Add if not exists MainQuotation Bool,
Add if not exists MainAccounts Bool,

Add if not exists AdjustmentNew Bool,
Add if not exists AdjustmentModify Bool,
Add if not exists AdjustmentSave Bool,
Add if not exists AdjustmentPost Bool,
Add if not exists AdjustmentDelete Bool,
Add if not exists AdjustmentPrint Bool,
Add if not exists AdjustmentReprint Bool,

Add if not exists PointOfSaleLineDiscountOverride Bool,
Add if not exists PointOfSaleGlobalDiscountOverride Bool,

Add if not exists PurchaseOrderApprove Bool,
Add if not exists OfflineSynchronize Bool,
Add if not exists ProcessPayment Bool,

Add if not exists Other3 Bool,
Add if not exists Other4 Bool,
Add if not exists Other5 Bool,
Add if not exists Other6 Bool,
Add if not exists Other7 Bool,
Add if not exists Other8 Bool,
Add if not exists Other9 Bool,
Add if not exists Other10 Bool,

Add if not exists GoodsReceiveNew Bool,
Add if not exists GoodsReceiveModify Bool,
Add if not exists GoodsReceivePost Bool,
Add if not exists GoodsReceiveSave Bool,
Add if not exists GoodsReceivePrint Bool,
Add if not exists GoodsReceiveReprint Bool,

Add if not exists PointOfSaleZeroRate Bool,
Add if not exists PointOfSaleProcessPayment Bool,
Add if not exists PointOfSalePriceCheck Bool,

Add if not exists SupplierModify Bool,

Add if not exists PointOfSaleNoPrint Bool,
Add if not exists CustomerModify Bool,
Add if not exists CustomerDelete Bool,
Add if not exists InventoryPrintTagsOnly Bool,
Add if not exists MainPurchasingReports Bool,

Add if not exists PointOfSaleOrderTransaction Bool,
Add if not exists MainOrder Bool,

Add if not exists QuotationNew Bool,
Add if not exists QuotationModify Bool,
Add if not exists QuotationSave Bool,
Add if not exists QuotationDelete Bool,
Add if not exists QuotationPrint Bool,
Add if not exists QuotationReprint Bool,
Add if not exists QuotationEmail Bool,
Add if not exists QuotationExport Bool,

Add if not exists PointOfSaleCashierReport Bool,

Add if not exists QuotationLineDiscount Bool,

Add if not exists PointOfSaleLineDiscountLevelOne Bool,
Add if not exists PointOfSaleLineDiscountLevelTwo Bool,
Add if not exists PointOfSaleLineDiscountLevelThree Bool,

Add if not exists MainCheckpoint Bool,
Add if not exists PointOfSaleLineDiscountToCost Bool,

Add if not exists PointOfSaleLineDiscountPercent Float,
Add if not exists PointOfSaleGlobalDiscountPercent Float,

Add if not exists MainQuickPrint Bool,

-- 2019-07-21 v4275

Add if not exists PointOfSaleEmailInvoice Bool,
Add if not exists PointOfSaleExportInvoice Bool,

-- 2019-11-24 v4333

Add if not exists PointOfSaleProductSearch Bool,
Add if not exists PointOfSaleProductSearchQuantity Bool,

-- 2020-01-23 v4354

Add if not exists PointOfSalePreBill Bool,


-- 2020-10-17 v4506
Add if not exists PointOfSaleSaveAsQuotation Bool,
Add if not exists PointOfSaleAddOneMore Bool,



-- 2021-05-08 v4723
Add if not exists PointOfSaleAssignTouchButtons Bool,