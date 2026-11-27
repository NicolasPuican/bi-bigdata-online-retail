USE DW_OnlineRetail;
GO

-- V1. Catálogo de no productos
SELECT COUNT(*) AS Filas_no_producto,
       CAST(100.0 * COUNT(*) / (SELECT COUNT(*) FROM staging.stg_OnlineRetail) AS DECIMAL(5,2)) AS Pct
FROM staging.stg_OnlineRetail s
JOIN dw.CatalogoNoProducto c ON c.StockCode = LTRIM(RTRIM(s.StockCode));
-- Esperado: 5812 | 0.54

-- V2. Conciliación de conteos
SELECT COUNT(*) AS Total_hechos,
       SUM(CAST(EsDuplicado AS INT)) AS Duplicados,
       COUNT(*) - SUM(CAST(EsDuplicado AS INT)) AS Filas_validas
FROM dw.FactTransaccion;
-- Esperado: 1067371 | 34251 | 1033120

-- V3. Auditoría completa
SELECT * FROM auditoria.EjecucionETL ORDER BY IdCarga;

-- V4. Distribución por tipo de movimiento
SELECT TipoMovimiento, COUNT(*) AS Filas, SUM(ImporteLinea) AS Importe
FROM dw.FactTransaccion
WHERE EsDuplicado = 0
GROUP BY TipoMovimiento
ORDER BY Filas DESC;
-- Esperado: VENTA 1003501 | CANCELACION 17916 | AJUSTE 5700 | NEGATIVO 3392 | NO_DETERMINADO 2611

-- V5. KPI de facturas canceladas desde el DW
SELECT COUNT(DISTINCT Invoice) AS Facturas,
       COUNT(DISTINCT CASE WHEN EsCancelacion = 1 THEN Invoice END) AS Facturas_C,
       CAST(100.0 * COUNT(DISTINCT CASE WHEN EsCancelacion = 1 THEN Invoice END)
            / COUNT(DISTINCT Invoice) AS DECIMAL(5,2)) AS Pct
FROM dw.FactTransaccion
WHERE EsDuplicado = 0;
-- Esperado: 53628 | 8292 | 15.46

-- V6. Negativas sin "C" y precio cero (H1)
SELECT TipoMovimiento, COUNT(*) AS Filas,
       SUM(CASE WHEN PrecioUnitario <= 0 THEN 1 ELSE 0 END) AS Con_precio_cero
FROM dw.FactTransaccion
WHERE EsDuplicado = 0 AND EsCantidadNegativa = 1 AND EsCancelacion = 0
GROUP BY TipoMovimiento;
-- Esperado: AJUSTE_NO_PRODUCTO 1 | 1 ; NEGATIVO_NO_CONFIRMADO 3392 | 3392

-- V7. Descomposición del monto cancelado (H2)
SELECT
  SUM(CASE WHEN EsCancelacion = 1 THEN ABS(ImporteLinea) ELSE 0 END)                        AS A_total_perfilado,
  SUM(CASE WHEN EsCancelacion = 1 AND EsDuplicado = 0 THEN ABS(ImporteLinea) ELSE 0 END)    AS B_sin_duplicados,
  SUM(CASE WHEN EsCancelacion = 1 AND EsDuplicado = 0
            AND TipoMovimiento = 'CANCELACION_EXPLICITA' THEN ABS(ImporteLinea) ELSE 0 END) AS C_sin_dup_y_no_producto,
  SUM(CASE WHEN EsCancelacion = 0 AND Cantidad > 0 AND PrecioUnitario > 0
           THEN ImporteLinea ELSE 0 END)                                                     AS Ventas_total_perfilado
FROM dw.FactTransaccion;
-- Esperado: 1527415.00 | 1462797.75 | 716532.13 | 20972594.55


SELECT bs.database_name,
       bs.backup_finish_date,
       bmf.physical_device_name
FROM msdb.dbo.backupset bs
JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name = 'DW_OnlineRetail'
ORDER BY bs.backup_finish_date DESC;

-- 1. ¿Existe el archivo? (File Exists = 1 significa que sí)
EXEC master.sys.xp_fileexist
  N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER01\MSSQL\Backup\DW_OnlineRetail.bak';

-- 2. ¿Qué archivos hay en la carpeta de respaldos?
EXEC master.sys.xp_dirtree
  N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER01\MSSQL\Backup', 1, 1;