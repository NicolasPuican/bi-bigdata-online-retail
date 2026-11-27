SELECT * FROM dw.CatalogoNoProducto;

SELECT c.name, t.name AS tipo
FROM sys.columns c
JOIN sys.types t ON c.user_type_id = t.user_type_id
WHERE c.object_id = OBJECT_ID('dw.FactTransaccion');