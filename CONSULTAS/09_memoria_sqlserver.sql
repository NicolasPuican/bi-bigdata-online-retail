/* 09_memoria_sqlserver.sql - Fija la memoria de SQL Server (control 4.3: "Memoria asignada").
   Propuesta para un equipo de 15,2 GB: SQL Server 4 GB y Spark 6 GB (--mem 6g). */
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'max server memory (MB)', 4096; RECONFIGURE;
EXEC sp_configure 'max server memory (MB)';          -- captura: config_value = run_value = 4096
SELECT @@VERSION AS Version_SQL_Server;               -- captura para E-04
SELECT cpu_count AS Hilos_logicos, physical_memory_kb/1024 AS RAM_MB FROM sys.dm_os_sys_info;
/* Para volver al valor por defecto al terminar:
   EXEC sp_configure 'max server memory (MB)', 2147483647; RECONFIGURE; */
