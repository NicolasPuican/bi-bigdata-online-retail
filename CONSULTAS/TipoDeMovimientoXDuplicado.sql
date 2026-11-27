USE DW_OnlineRetail;
SELECT EsDuplicado, TipoMovimiento,
       COUNT(*) AS Filas,
       SUM(ABS(ImporteLinea)) AS Importe_abs
FROM dw.FactTransaccion
WHERE EsSintetico = 0 AND EsCancelacion = 1
GROUP BY EsDuplicado, TipoMovimiento
ORDER BY EsDuplicado, Importe_abs DESC;