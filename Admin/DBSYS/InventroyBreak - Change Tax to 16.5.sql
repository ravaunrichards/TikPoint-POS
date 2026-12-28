UPDATE InventoryBreak
SET SellingPrice = BasePrice * 1.165, QuantitySellingPrice = QuantityBasePrice * 1.165
WHERE SellingPrice <> BasePrice