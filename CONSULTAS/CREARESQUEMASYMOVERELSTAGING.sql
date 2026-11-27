USE DW_OnlineRetail;
GO

CREATE SCHEMA staging;
GO
CREATE SCHEMA dw;
GO
CREATE SCHEMA auditoria;
GO

-- Mover las tablas de staging al esquema staging
ALTER SCHEMA staging TRANSFER dbo.stg_OnlineRetail;
ALTER SCHEMA staging TRANSFER dbo.stg_OnlineRetail_0910;
ALTER SCHEMA staging TRANSFER dbo.stg_OnlineRetail_1011;
GO

-- Comprobar
SELECT s.name AS esquema, t.name AS tabla
FROM sys.tables t
JOIN sys.schemas s ON s.schema_id = t.schema_id
ORDER BY s.name, t.name;



USE DW_OnlineRetail;
GO

/* Re-ejecutable: borra en orden inverso a las dependencias */
IF OBJECT_ID('dw.FactTransaccion')      IS NOT NULL DROP TABLE dw.FactTransaccion;
IF OBJECT_ID('dw.DimCliente')           IS NOT NULL DROP TABLE dw.DimCliente;
IF OBJECT_ID('dw.DimPais')              IS NOT NULL DROP TABLE dw.DimPais;
IF OBJECT_ID('dw.DimProducto')          IS NOT NULL DROP TABLE dw.DimProducto;
IF OBJECT_ID('dw.DimFecha')             IS NOT NULL DROP TABLE dw.DimFecha;
IF OBJECT_ID('auditoria.EjecucionETL')  IS NOT NULL DROP TABLE auditoria.EjecucionETL;
GO

/* ---------- AUDITORIA ---------- */
CREATE TABLE auditoria.EjecucionETL (
    IdCarga          INT IDENTITY(1,1) PRIMARY KEY,
    FechaEjecucion   DATETIME      NOT NULL DEFAULT GETDATE(),
    Etapa            VARCHAR(40)   NOT NULL,
    FilasLeidas      INT           NULL,
    FilasInsertadas  INT           NULL,
    FilasRechazadas  INT           NULL,
    Estado           VARCHAR(15)   NOT NULL,
    Mensaje          VARCHAR(500)  NULL
);
GO

/* ---------- DIMENSIONES ---------- */
CREATE TABLE dw.DimFecha (
    FechaKey   INT IDENTITY(1,1) PRIMARY KEY,
    Fecha      DATE        NOT NULL UNIQUE,
    Dia        TINYINT     NOT NULL,
    Mes        TINYINT     NOT NULL,
    NombreMes  VARCHAR(15) NOT NULL,
    Trimestre  TINYINT     NOT NULL,
    Anio       SMALLINT    NOT NULL
);

CREATE TABLE dw.DimProducto (
    ProductoKey  INT IDENTITY(1,1) PRIMARY KEY,
    StockCode    VARCHAR(20)  NOT NULL UNIQUE,
    Descripcion  VARCHAR(255) NULL
);

CREATE TABLE dw.DimPais (
    PaisKey     INT IDENTITY(1,1) PRIMARY KEY,
    Pais        VARCHAR(60) NOT NULL UNIQUE,
    CodigoISO   CHAR(3)     NULL,   -- se completa con el catalogo F2
    Region      VARCHAR(40) NULL
);

CREATE TABLE dw.DimCliente (
    ClienteKey  INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID  VARCHAR(20) NOT NULL UNIQUE
);

/* Fila para las ventas sin CustomerID (debe quedar con ClienteKey = 1) */
INSERT INTO dw.DimCliente (CustomerID) VALUES ('DESCONOCIDO');
GO

/* ---------- TABLA DE HECHOS ---------- */
CREATE TABLE dw.FactTransaccion (
    TransaccionKey     BIGINT IDENTITY(1,1) PRIMARY KEY,
    Invoice            VARCHAR(20)   NOT NULL,   -- dimension degenerada
    FechaKey           INT           NOT NULL REFERENCES dw.DimFecha(FechaKey),
    ProductoKey        INT           NOT NULL REFERENCES dw.DimProducto(ProductoKey),
    ClienteKey         INT           NOT NULL REFERENCES dw.DimCliente(ClienteKey),
    PaisKey            INT           NOT NULL REFERENCES dw.DimPais(PaisKey),
    FechaHora          DATETIME      NOT NULL,
    Cantidad           INT           NOT NULL,
    PrecioUnitario     DECIMAL(10,2) NOT NULL,
    ImporteLinea       DECIMAL(18,2) NOT NULL,   -- Cantidad * PrecioUnitario
    TipoMovimiento     VARCHAR(30)   NOT NULL
        CHECK (TipoMovimiento IN ('VENTA','CANCELACION_EXPLICITA',
               'NEGATIVO_NO_CONFIRMADO','AJUSTE_NO_PRODUCTO','NO_DETERMINADO')),
    EsCancelacion      BIT           NOT NULL DEFAULT 0,
    EsCantidadNegativa BIT           NOT NULL DEFAULT 0,
    EsDuplicado        BIT           NOT NULL DEFAULT 0,
    EsSintetico        BIT           NOT NULL DEFAULT 0,
    IdCarga            INT           NOT NULL REFERENCES auditoria.EjecucionETL(IdCarga)
);
GO

/* ---------- COMPROBACION ---------- */
SELECT s.name AS esquema, t.name AS tabla
FROM sys.tables t
JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE s.name IN ('dw','auditoria')
ORDER BY s.name, t.name;

SELECT ClienteKey, CustomerID FROM dw.DimCliente;