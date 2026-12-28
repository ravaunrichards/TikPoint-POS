UPDATE Inventory
SET Taxable = False, TaxRate = 0,  TaxClass = 'NON', SellingPrice = 0, BasePrice = 0, Cost = 0, Markup = 0
WHERE Department = 'DEPOSIT'