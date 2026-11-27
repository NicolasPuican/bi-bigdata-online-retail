USE DW_OnlineRetail;
SELECT DISTINCT Mes, NombreMes FROM dw.DimFecha WHERE Mes IN (1, 11) ORDER BY Mes;

USE DW_OnlineRetail;
GO
CREATE OR ALTER PROCEDURE dw.usp_CompletarCalendario
    @Desde DATE = '2009-12-01',
    @Hasta DATE = '2011-12-31'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ins INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        ;WITH n AS (
            SELECT TOP (DATEDIFF(DAY, @Desde, @Hasta) + 1)
                   ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
            FROM sys.all_objects a CROSS JOIN sys.all_objects b
        ), f AS (
            SELECT DATEADD(DAY, i, @Desde) AS Fecha FROM n
        )
        INSERT INTO dw.DimFecha (Fecha, Dia, Mes, NombreMes, Trimestre, Anio)
        SELECT Fecha, DAY(Fecha), MONTH(Fecha), DATENAME(MONTH, Fecha),
               DATEPART(QUARTER, Fecha), YEAR(Fecha)
        FROM f
        WHERE NOT EXISTS (SELECT 1 FROM dw.DimFecha d WHERE d.Fecha = f.Fecha);
        SET @ins = @@ROWCOUNT;

        INSERT INTO auditoria.EjecucionETL (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado, Mensaje)
        VALUES ('DimFecha_Calendario', DATEDIFF(DAY, @Desde, @Hasta) + 1, @ins, 0, 'OK',
                'Dias sin ventas agregados para formar un calendario continuo');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('DimFecha_Calendario', 'ERROR', LEFT(ERROR_MESSAGE(), 500));
        THROW;
    END CATCH
END;
GO

EXEC dw.usp_CompletarCalendario;

-- Verificación 1: filas = días esperados (debe dar 761 = 761)
SELECT MIN(Fecha) AS Desde, MAX(Fecha) AS Hasta, COUNT(*) AS Filas,
       DATEDIFF(DAY, MIN(Fecha), MAX(Fecha)) + 1 AS Dias_esperados
FROM dw.DimFecha;
-- Verificación 2: no debe devolver ninguna fila (un solo nombre por mes)
SELECT Mes FROM dw.DimFecha GROUP BY Mes HAVING COUNT(DISTINCT NombreMes) > 1;
-- Auditoría
SELECT TOP 3 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;


USE DW_OnlineRetail;
SELECT COUNT(*) AS Productos,
       SUM(CASE WHEN Descripcion IS NULL THEN 1 ELSE 0 END) AS Sin_descripcion
FROM dw.DimProducto;


SELECT SUM(CASE WHEN Descripcion IS NULL THEN 1 ELSE 0 END) AS Nulas,
       SUM(CASE WHEN Descripcion = ''     THEN 1 ELSE 0 END) AS Texto_vacio
FROM dw.DimProducto;                       -- esperado: 353 / 0

SELECT f.TipoMovimiento, COUNT(*) AS Filas, SUM(f.ImporteLinea) AS Importe
FROM dw.FactTransaccion f JOIN dw.DimProducto p ON p.ProductoKey = f.ProductoKey
WHERE p.Descripcion IS NULL AND f.EsSintetico = 0 AND f.EsDuplicado = 0
GROUP BY f.TipoMovimiento;                 -- se espera poco o nada de VENTA