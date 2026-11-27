--Ejecucion de un nuevo scrip (CATALOGO DE NO PRODUCTOS
)
USE DW_OnlineRetail;
GO

IF OBJECT_ID('dw.CatalogoNoProducto') IS NOT NULL DROP TABLE dw.CatalogoNoProducto;
CREATE TABLE dw.CatalogoNoProducto (
    StockCode VARCHAR(20) NOT NULL PRIMARY KEY,
    Motivo    VARCHAR(40) NOT NULL
);

INSERT INTO dw.CatalogoNoProducto (StockCode, Motivo) VALUES
('POST','Envio'), ('DOT','Envio'), ('C2','Transporte'), ('C3','Transporte'),
('M','Ajuste manual'), ('D','Descuento'),
('ADJUST','Ajuste contable'), ('ADJUST2','Ajuste contable'), ('B','Ajuste contable'),
('BANK CHARGES','Cargo bancario'), ('AMAZONFEE','Comision'), ('CRUK','Comision'),
('S','Muestras'), ('TEST001','Prueba'), ('TEST002','Prueba');
GO

-- Verificacion
SELECT COUNT(*) AS Filas_no_producto,
       CAST(100.0 * COUNT(*) / (SELECT COUNT(*) FROM staging.stg_OnlineRetail) AS DECIMAL(5,2)) AS Pct
FROM staging.stg_OnlineRetail s
JOIN dw.CatalogoNoProducto c ON c.StockCode = LTRIM(RTRIM(s.StockCode));