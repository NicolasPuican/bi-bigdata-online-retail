	SELECT Invoice, StockCode, Description, Quantity, Price, InvoiceDate,
       ABS(Quantity * Price) AS Importe
FROM staging.stg_OnlineRetail
WHERE Invoice LIKE 'C%'
  AND (Description LIKE 'PAPER CRAFT%' OR Description LIKE 'MEDIUM CERAMIC TOP%')
ORDER BY Importe DESC;