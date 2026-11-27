SET STATISTICS TIME ON;


-- Q3: Distribución por país
SELECT pa.Pais,
       COUNT(DISTINCT f.Invoice) AS facturas,
       COUNT(DISTINCT CASE WHEN f.Invoice LIKE 'C%' THEN f.Invoice END) AS canceladas
FROM dw.FactTransaccion f
JOIN dw.DimPais pa ON pa.PaisKey = f.PaisKey
WHERE f.EsDuplicado = 0
GROUP BY pa.Pais;



-- Q1: KPI mensual
SELECT YEAR(FechaHora) AS anio, MONTH(FechaHora) AS mes,
       COUNT(DISTINCT Invoice) AS facturas,
       COUNT(DISTINCT CASE WHEN Invoice LIKE 'C%' THEN Invoice END) AS canceladas
FROM dw.FactTransaccion
WHERE EsDuplicado = 0
GROUP BY YEAR(FechaHora), MONTH(FechaHora)
ORDER BY anio, mes;


-- Q2: Ranking de productos por valor cancelado (Top 10)
SELECT TOP 10 p.StockCode, SUM(ABS(f.ImporteLinea)) AS valor
FROM dw.FactTransaccion f
JOIN dw.DimProducto p ON p.ProductoKey = f.ProductoKey
WHERE f.EsDuplicado = 0 AND f.TipoMovimiento = 'CANCELACION_EXPLICITA'
GROUP BY p.StockCode
ORDER BY valor DESC;
