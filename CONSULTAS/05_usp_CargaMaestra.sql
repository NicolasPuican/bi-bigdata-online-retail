/* =====================================================================
   05_usp_CargaMaestra.sql  -  VERSION CON FILTRO DE SINTETICOS (S-06)
   Ejecutar de nuevo (CREATE OR ALTER) ANTES de generar el dataset x10:
   asi la conciliacion del job nocturno ignora las filas sinteticas y
   no marca DESCUADRE mientras existan.
   Cambios respecto a la version anterior: solo los dos filtros
   "WHERE EsSintetico = 0" en la conciliacion.
   ===================================================================== */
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

        /* 2. Dimensiones */
        EXEC dw.usp_CargarDimensiones;

        IF @SimularError = 1
            THROW 50002, 'Error simulado (prueba controlada) antes de cargar hechos.', 1;

        /* 3. Hechos */
        EXEC dw.usp_CargarHechos @Recargar = @Recargar;

        /* 4. Conciliacion (solo filas reales: EsSintetico = 0) */
        SELECT @sumStg = SUM(CAST(Quantity AS DECIMAL(18,2)) * Price)
        FROM staging.stg_OnlineRetail;
        SELECT @filasFact = COUNT(*), @sumFact = SUM(ImporteLinea)
        FROM dw.FactTransaccion
        WHERE EsSintetico = 0;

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

/* Comprobacion rapida (debe terminar en OK) */
EXEC dw.usp_CargaMaestra;
SELECT TOP 8 * FROM auditoria.EjecucionETL ORDER BY IdCarga DESC;
