
SELECT IdCarga, FechaEjecucion, Etapa, FilasInsertadas, Estado
FROM auditoria.EjecucionETL
WHERE Etapa = 'FactTransaccion'
ORDER BY IdCarga;

SELECT servicename, status_desc, startup_type_desc FROM sys.dm_server_services;