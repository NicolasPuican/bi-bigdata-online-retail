-- A. Volumen total
SELECT COUNT(*) AS Total_filas FROM stg_OnlineRetail;

-- B. Cancelaciones (facturas que empiezan con C) y su peso
SELECT SUM(CASE WHEN Invoice LIKE 'C%' THEN 1 ELSE 0 END) AS Filas_cancelacion,
       CAST(100.0 * SUM(CASE WHEN Invoice LIKE 'C%' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Pct_cancelacion
FROM stg_OnlineRetail;

-- C. Datos faltantes y valores no válidos
SELECT SUM(CASE WHEN Customer_ID IS NULL THEN 1 ELSE 0 END) AS Sin_cliente,
       SUM(CASE WHEN Description IS NULL THEN 1 ELSE 0 END) AS Sin_descripcion,
       SUM(CASE WHEN Quantity <= 0 AND Invoice NOT LIKE 'C%' THEN 1 ELSE 0 END) AS Cantidad_no_positiva_sin_C,
       SUM(CASE WHEN Price <= 0 THEN 1 ELSE 0 END) AS Precio_no_positivo
FROM stg_OnlineRetail;

-- D. Facturas que aparecen en las dos hojas (el solapamiento)
SELECT COUNT(DISTINCT a.Invoice) AS Facturas_en_ambas_hojas
FROM stg_OnlineRetail a
JOIN stg_OnlineRetail b
  ON a.Invoice = b.Invoice
 AND a.Hoja_Origen = '2009-2010'
 AND b.Hoja_Origen = '2010-2011';

 -- E. Cancelaciones medidas por FACTURA (no por fila)
SELECT COUNT(DISTINCT Invoice) AS Facturas_distintas,
       COUNT(DISTINCT CASE WHEN Invoice LIKE 'C%' THEN Invoice END) AS Facturas_cancelacion,
       CAST(100.0 * COUNT(DISTINCT CASE WHEN Invoice LIKE 'C%' THEN Invoice END)
            / COUNT(DISTINCT Invoice) AS DECIMAL(5,2)) AS Pct_facturas_cancelacion
FROM stg_OnlineRetail;

-- F. Cancelaciones medidas en DINERO (antes de deduplicar)
SELECT SUM(CASE WHEN Invoice LIKE 'C%' THEN ABS(Quantity * Price) ELSE 0 END) AS Monto_cancelado,
       SUM(CASE WHEN Invoice NOT LIKE 'C%' AND Quantity > 0 AND Price > 0 THEN Quantity * Price ELSE 0 END) AS Monto_ventas
FROM stg_OnlineRetail;

-- G. Filas exactamente repetidas (todas las columnas iguales)
SELECT COUNT(*) AS Grupos_repetidos, SUM(n - 1) AS Filas_en_exceso
FROM (
    SELECT Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country,
           COUNT(*) AS n
    FROM stg_OnlineRetail
    GROUP BY Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country
    HAVING COUNT(*) > 1
) t;

-- H. Duplicados: entre hojas vs dentro de una misma hoja
SELECT SUM(CASE WHEN hojas = 1 THEN n - 1 ELSE 0 END) AS Exceso_dentro_de_una_hoja,
       SUM(CASE WHEN hojas = 2 THEN n - 1 ELSE 0 END) AS Exceso_entre_hojas
FROM (
    SELECT Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country,
           COUNT(*) AS n,
           COUNT(DISTINCT Hoja_Origen) AS hojas
    FROM stg_OnlineRetail
    GROUP BY Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country
    HAVING COUNT(*) > 1
) t;