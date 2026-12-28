Alter TABLE PurchaseDetail
Add if not exists QuantityOnHand Float,
Add if not exists QuantityCounted Float,
Add if not exists UOMQuantityOrdered Float,
Add if not exists UOMQuantityCounted Float,
Add if not exists UOMQuantityOnHand Float,
Add if not exists UOMQuantityReceived Float,
Add if not exists UOMQuantityDue Float,
Add if not exists UOMUnitCost Money,



REDEFINE QuantityOrdered Float,
REDEFINE QuantityReceived Float,

Add if not exists QuantityReorder Float,