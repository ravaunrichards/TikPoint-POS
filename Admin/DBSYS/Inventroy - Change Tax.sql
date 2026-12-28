UPDATE Inventory
SET Taxable = False, TaxRate = 0,  TaxClass = 'NON', SellingPrice = BasePrice 
WHERE Department = 'DEPOSIT'