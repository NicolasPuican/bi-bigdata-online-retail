USE DW_OnlineRetail;
GO

CREATE OR ALTER PROCEDURE dw.usp_CargaMaestra
    @Recargar     BIT = 0,
    @SimularError BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @filasStg INT, @filasFact INT, @dif INT,
            @sumStg DECIMAL(18,2), @sumFact DECIMAL(18,2),
            @estado VARCHAR(15), @msg VARCHAR(500);

    BEGIN TRY
        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('usp_CargaMaestra', 'INICIO',
                'Recargar=' + CAST(@Recargar AS VARCHAR(1)) +
                '; SimularError=' + CAST(@SimularError AS VARCHAR(1)));

        /* 1. Validacion de entrada */
        SELECT @filasStg = COUNT(*) FROM staging.stg_OnlineRetail;
        IF @filasStg = 0
            THROW 50001, 'Validacion: staging.stg_OnlineRetail esta vacia.', 1;

        /* 2. Dimensiones (antes que los hechos) */
        EXEC dw.usp_CargarDimensiones;

        /* Prueba de error controlado */
        IF @SimularError = 1
            THROW 50002, 'Error simulado (prueba controlada) antes de cargar hechos.', 1;

        /* 3. Hechos */
        EXEC dw.usp_CargarHechos @Recargar = @Recargar;

        /* 4. Conciliacion: conteos y sumas staging vs DW */
        SELECT @sumStg = SUM(CAST(Quantity AS DECIMAL(18,2)) * Price)
        FROM staging.stg_OnlineRetail;
        SELECT @filasFact = COUNT(*), @sumFact = SUM(ImporteLinea)
        FROM dw.FactTransaccion;

        SET @dif = @filasStg - @filasFact;
        SET @estado = CASE WHEN @dif = 0 AND ABS(@sumStg - @sumFact) <= 0.01
                           THEN 'OK' ELSE 'DESCUADRE' END;
        SET @msg = 'Importe staging=' + CAST(@sumStg AS VARCHAR(30)) +
                   '; importe DW=' + CAST(@sumFact AS VARCHAR(30));

        INSERT INTO auditoria.EjecucionETL
            (Etapa, FilasLeidas, FilasInsertadas, FilasRechazadas, Estado, Mensaje)
        VALUES ('Conciliacion', @filasStg, @filasFact, @dif, @estado, @msg);

        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('usp_CargaMaestra', 'FIN', 'Conciliacion: ' + @estado);
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        INSERT INTO auditoria.EjecucionETL (Etapa, Estado, Mensaje)
        VALUES ('usp_CargaMaestra', 'ERROR', LEFT(ERROR_MESSAGE(), 500));
        THROW;
    END CATCH
END;
GO


--Prueba 1
EXEC dw.usp_CargaMaestra;
SELECT TOP 12 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;


--Prueba 2
EXEC dw.usp_CargaMaestra @SimularError = 1;   -- debe mostrar el error 50002
SELECT TOP 5 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;
SELECT COUNT(*) AS Filas_en_DW FROM dw.FactTransaccion;   -- debe seguir en 1 067 371

--filas nuevas generadas por el Job (TRABAJO AGENTE SQL SERVER)
SELECT TOP 8 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;