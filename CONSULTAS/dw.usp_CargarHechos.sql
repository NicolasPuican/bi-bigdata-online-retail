--CARGAR LA TABLA DE HECHOS: 
USE DW_OnlineRetail;
GO

CREATE OR ALTER PROCEDURE dw.usp_CargarHechos
    @Recargar BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @IdCarga INT, @leidas INT, @ins INT, @dup INT;
    DECLARE @ClienteDesconocido INT =
        (SELECT ClienteKey FROM dw.DimCliente WHERE CustomerID = 'DESCONOCIDO');

    BEGIN TRY
        SELECT @leidas = COUNT(*) FROM staging.stg_OnlineRetail;

        IF EXISTS (SELECT 1 FROM dw.FactTransaccion) AND @Recargar = 0
        BEGIN
            INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado, Mensaje)
            VALUES ('FactTransaccion', @leidas, 0, 0, 'OMITIDO', 'Ya existen hechos; use @Recargar = 1');
            RETURN;
        END

        BEGIN TRANSACTION;

        IF @Recargar = 1 DELETE FROM dw.FactTransaccion;

        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, Estado)
        VALUES ('FactTransaccion', @leidas, 'EN PROCESO');
        SET @IdCarga = SCOPE_IDENTITY();

        ;WITH base AS (
            SELECT *,
                   ROW_NUMBER() OVER (
                       PARTITION BY Invoice, StockCode, Description, Quantity,
                                    InvoiceDate, Price, Customer_ID, Country
                       ORDER BY Hoja_Origen) AS rn
            FROM staging.stg_OnlineRetail
        )
        INSERT INTO dw.FactTransaccion
            (Invoice, FechaKey, ProductoKey, ClienteKey, PaisKey, FechaHora,
             Cantidad, PrecioUnitario, ImporteLinea, TipoMovimiento,
             EsCancelacion, EsCantidadNegativa, EsDuplicado, EsSintetico, IdCarga)
        SELECT
            b.Invoice,
            df.FechaKey,
            dp.ProductoKey,
            COALESCE(dc.ClienteKey, @ClienteDesconocido),
            dpa.PaisKey,
            TRY_CONVERT(datetime, b.InvoiceDate, 103),
            b.Quantity,
            b.Price,
            CAST(b.Quantity AS DECIMAL(18,2)) * b.Price,
            CASE
                WHEN np.StockCode IS NOT NULL                   THEN 'AJUSTE_NO_PRODUCTO'
                WHEN b.Quantity < 0 AND b.Invoice NOT LIKE 'C%' THEN 'NEGATIVO_NO_CONFIRMADO'
                WHEN b.Price <= 0 OR b.Quantity = 0             THEN 'NO_DETERMINADO'
                WHEN b.Invoice LIKE 'C%'                        THEN 'CANCELACION_EXPLICITA'
                ELSE 'VENTA'
            END,
            CASE WHEN b.Invoice LIKE 'C%' THEN 1 ELSE 0 END,
            CASE WHEN b.Quantity < 0      THEN 1 ELSE 0 END,
            CASE WHEN b.rn > 1            THEN 1 ELSE 0 END,
            0,
            @IdCarga
        FROM base b
        JOIN dw.DimFecha    df  ON df.Fecha     = CAST(TRY_CONVERT(datetime, b.InvoiceDate, 103) AS DATE)
        JOIN dw.DimProducto dp  ON dp.StockCode = LTRIM(RTRIM(b.StockCode))
        JOIN dw.DimPais     dpa ON dpa.Pais     = LTRIM(RTRIM(b.Country))
        LEFT JOIN dw.DimCliente dc ON dc.CustomerID = LTRIM(RTRIM(b.Customer_ID))
        LEFT JOIN dw.CatalogoNoProducto np ON np.StockCode = LTRIM(RTRIM(b.StockCode));
        SET @ins = @@ROWCOUNT;

        SELECT @dup = COUNT(*) FROM dw.FactTransaccion WHERE IdCarga = @IdCarga AND EsDuplicado = 1;

        UPDATE auditoria.EjecucionETL
        SET FilasInsertadas = @ins,
            FilasRechazadas = @leidas - @ins,
            Estado = 'OK',
            Mensaje = 'Duplicados marcados (Q-03): ' + CAST(@dup AS VARCHAR(12))
        WHERE IdCarga = @IdCarga;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('usp_CargarHechos', 'ERROR', LEFT(ERROR_MESSAGE(), 500));
        THROW;
    END CATCH
END;
GO

EXEC dw.usp_CargarHechos @Recargar = 1;


--Verificaciones: 
-- 1. Conciliación de conteos (RNF-03)
SELECT COUNT(*) AS Total_hechos,
       SUM(CAST(EsDuplicado AS INT)) AS Duplicados,
       COUNT(*) - SUM(CAST(EsDuplicado AS INT)) AS Filas_validas
FROM dw.FactTransaccion;

-- 2. Auditoría de la carga
SELECT TOP 3 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;

-- 3. Distribución por tipo de movimiento (solo filas válidas)
SELECT TipoMovimiento, COUNT(*) AS Filas, SUM(ImporteLinea) AS Importe
FROM dw.FactTransaccion
WHERE EsDuplicado = 0
GROUP BY TipoMovimiento
ORDER BY Filas DESC;

-- 4. KPI de facturas canceladas, ahora desde el DW
SELECT COUNT(DISTINCT Invoice) AS Facturas,
       COUNT(DISTINCT CASE WHEN EsCancelacion = 1 THEN Invoice END) AS Facturas_C,
       CAST(100.0 * COUNT(DISTINCT CASE WHEN EsCancelacion = 1 THEN Invoice END)
            / COUNT(DISTINCT Invoice) AS DECIMAL(5,2)) AS Pct
FROM dw.FactTransaccion
WHERE EsDuplicado = 0;


--HIPOTESIS 
-- H1. ¿Las cantidades negativas sin "C" tienen precio 0?
SELECT TipoMovimiento,
       COUNT(*) AS Filas,
       SUM(CASE WHEN PrecioUnitario <= 0 THEN 1 ELSE 0 END) AS Con_precio_cero
FROM dw.FactTransaccion
WHERE EsDuplicado = 0 AND EsCantidadNegativa = 1 AND EsCancelacion = 0
GROUP BY TipoMovimiento;

-- H2. Descomponer la caída del monto cancelado
SELECT
  SUM(CASE WHEN EsCancelacion = 1 THEN ABS(ImporteLinea) ELSE 0 END)                         AS A_total_perfilado,
  SUM(CASE WHEN EsCancelacion = 1 AND EsDuplicado = 0 THEN ABS(ImporteLinea) ELSE 0 END)     AS B_sin_duplicados,
  SUM(CASE WHEN EsCancelacion = 1 AND EsDuplicado = 0
            AND TipoMovimiento = 'CANCELACION_EXPLICITA' THEN ABS(ImporteLinea) ELSE 0 END)  AS C_sin_dup_y_no_producto,
  SUM(CASE WHEN EsCancelacion = 0 AND Cantidad > 0 AND PrecioUnitario > 0
           THEN ImporteLinea ELSE 0 END)                                                      AS Ventas_total_perfilado
FROM dw.FactTransaccion;