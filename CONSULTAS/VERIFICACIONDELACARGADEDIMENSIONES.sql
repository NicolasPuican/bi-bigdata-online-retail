--Verificacion de la carga de dimensiones: 
-- 1.   
SELECT 'DimFecha' AS tabla, COUNT(*) AS filas FROM dw.DimFecha
UNION ALL SELECT 'DimProducto', COUNT(*) FROM dw.DimProducto
UNION ALL SELECT 'DimPais',     COUNT(*) FROM dw.DimPais
UNION ALL SELECT 'DimCliente',  COUNT(*) FROM dw.DimCliente;

-- 2. Auditoria
SELECT * FROM auditoria.EjecucionETL ORDER BY IdCarga;

-- 3. Causa (e): StockCode con mas de una descripcion
SELECT COUNT(*) AS StockCode_con_varias_descripciones
FROM (SELECT LTRIM(RTRIM(StockCode)) AS sc
      FROM staging.stg_OnlineRetail
      WHERE Description IS NOT NULL
      GROUP BY LTRIM(RTRIM(StockCode))
      HAVING COUNT(DISTINCT LTRIM(RTRIM(Description))) > 1) t;

-- 4. Causa (f): clientes asociados a mas de un pais
SELECT COUNT(*) AS Clientes_en_varios_paises
FROM (SELECT Customer_ID
      FROM staging.stg_OnlineRetail
      WHERE Customer_ID IS NOT NULL
      GROUP BY Customer_ID
      HAVING COUNT(DISTINCT Country) > 1) t;

--Pendiente: probar que no duplica
--En la auditoría solo hay 4 filas, es decir, el procedimiento se ejecutó una vez. Ejecútalo una segunda vez
EXEC dw.usp_CargarDimensiones;
SELECT * FROM auditoria.EjecucionETL ORDER BY IdCarga;

--Siguiente paso
--Te falta pasarme el resultado de la consulta de los códigos que no son producto (la causa b). 
SELECT LTRIM(RTRIM(StockCode)) AS StockCode,
       MIN(Description) AS Descripcion_ejemplo,
       COUNT(*) AS Filas
FROM staging.stg_OnlineRetail
WHERE LTRIM(RTRIM(StockCode)) NOT LIKE '[0-9][0-9][0-9][0-9][0-9]%'
GROUP BY LTRIM(RTRIM(StockCode))
ORDER BY Filas DESC;






