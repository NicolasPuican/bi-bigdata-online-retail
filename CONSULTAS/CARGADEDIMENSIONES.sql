/* CARGAR LAS DIMENSIONES*/
USE DW_OnlineRetail;
GO

CREATE OR ALTER PROCEDURE dw.usp_CargarDimensiones
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @leidas INT, @ins INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @leidas = COUNT(*) FROM staging.stg_OnlineRetail;

        /* ---------- DimFecha ---------- */
        INSERT INTO dw.DimFecha (Fecha, Dia, Mes, NombreMes, Trimestre, Anio)
        SELECT f, DAY(f), MONTH(f), DATENAME(MONTH, f), DATEPART(QUARTER, f), YEAR(f)
        FROM (SELECT DISTINCT CAST(TRY_CONVERT(datetime, InvoiceDate, 103) AS DATE) AS f
              FROM staging.stg_OnlineRetail) x
        WHERE f IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM dw.DimFecha d WHERE d.Fecha = x.f);
        SET @ins = @@ROWCOUNT;
        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado)
        VALUES ('DimFecha', @leidas, @ins, 0, 'OK');

        /* ---------- DimProducto (1 descripcion por StockCode: la mas frecuente no nula) ---------- */
        INSERT INTO dw.DimProducto (StockCode, Descripcion)
        SELECT sc, ds
        FROM (
            SELECT sc, ds,
                   ROW_NUMBER() OVER (PARTITION BY sc
                        ORDER BY CASE WHEN ds IS NULL THEN 1 ELSE 0 END, COUNT(*) DESC, ds) AS rn
            FROM (SELECT LTRIM(RTRIM(StockCode)) AS sc,
                         NULLIF(LTRIM(RTRIM(Description)), '') AS ds
                  FROM staging.stg_OnlineRetail
                  WHERE StockCode IS NOT NULL) s
            GROUP BY sc, ds
        ) p
        WHERE rn = 1
          AND NOT EXISTS (SELECT 1 FROM dw.DimProducto d WHERE d.StockCode = p.sc);
        SET @ins = @@ROWCOUNT;
        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado)
        VALUES ('DimProducto', @leidas, @ins, 0, 'OK');

        /* ---------- DimPais ---------- */
        INSERT INTO dw.DimPais (Pais)
        SELECT DISTINCT LTRIM(RTRIM(Country)) AS p
        FROM staging.stg_OnlineRetail s
        WHERE Country IS NOT NULL AND LTRIM(RTRIM(Country)) <> ''
          AND NOT EXISTS (SELECT 1 FROM dw.DimPais d WHERE d.Pais = LTRIM(RTRIM(s.Country)));
        SET @ins = @@ROWCOUNT;
        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado)
        VALUES ('DimPais', @leidas, @ins, 0, 'OK');

        /* ---------- DimCliente (los nulos ya tienen la fila DESCONOCIDO) ---------- */
        INSERT INTO dw.DimCliente (CustomerID)
        SELECT DISTINCT LTRIM(RTRIM(Customer_ID)) AS c
        FROM staging.stg_OnlineRetail s
        WHERE Customer_ID IS NOT NULL AND LTRIM(RTRIM(Customer_ID)) <> ''
          AND NOT EXISTS (SELECT 1 FROM dw.DimCliente d WHERE d.CustomerID = LTRIM(RTRIM(s.Customer_ID)));
        SET @ins = @@ROWCOUNT;
        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado)
        VALUES ('DimCliente', @leidas, @ins, 0, 'OK');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('usp_CargarDimensiones', 'ERROR', LEFT(ERROR_MESSAGE(), 500));
        THROW;
    END CATCH
END;
GO

EXEC dw.usp_CargarDimensiones;
GO