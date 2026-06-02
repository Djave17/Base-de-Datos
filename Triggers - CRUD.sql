--Crear una tabla TblAuditoria (id, usuario, accion, hora)
-- Crear un trigger por cada operacion del CRUD que se realiza en todas las tablas

/* =========================================================
   1. Crear tabla de auditoría
   ========================================================= */

IF OBJECT_ID('dbo.TblAuditoria', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.TblAuditoria (
        id INT IDENTITY(1,1) PRIMARY KEY,
        usuario NVARCHAR(128) NOT NULL,
        accion NVARCHAR(200) NOT NULL,
        hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
END;
GO

/* =========================================================
   2. Crear triggers de auditoría para todas las tablas
   ========================================================= */

DECLARE @SchemaName SYSNAME;
DECLARE @TableName SYSNAME;
DECLARE @SQL NVARCHAR(MAX);

DECLARE cursor_tablas CURSOR FOR
SELECT 
    s.name AS SchemaName,
    t.name AS TableName
FROM sys.tables t
INNER JOIN sys.schemas s 
    ON t.schema_id = s.schema_id
WHERE t.is_ms_shipped = 0
  AND t.name <> 'TblAuditoria';

OPEN cursor_tablas;

FETCH NEXT FROM cursor_tablas 
INTO @SchemaName, @TableName;

WHILE @@FETCH_STATUS = 0
BEGIN
    /* ==========================
       Trigger INSERT
       ========================== */
    SET @SQL = '
CREATE OR ALTER TRIGGER ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME('trg_Audit_Insert_' + @TableName) + '
ON ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME(@TableName) + '
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.TblAuditoria (usuario, accion, hora)
    VALUES (
        SUSER_SNAME(),
        ''INSERT en tabla ' + @SchemaName + '.' + @TableName + ''',
        SYSDATETIME()
    );
END;
';

    EXEC sp_executesql @SQL;

    /* ==========================
       Trigger UPDATE
       ========================== */
    SET @SQL = '
CREATE OR ALTER TRIGGER ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME('trg_Audit_Update_' + @TableName) + '
ON ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME(@TableName) + '
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.TblAuditoria (usuario, accion, hora)
    VALUES (
        SUSER_SNAME(),
        ''UPDATE en tabla ' + @SchemaName + '.' + @TableName + ''',
        SYSDATETIME()
    );
END;
';

    EXEC sp_executesql @SQL;

    /* ==========================
       Trigger DELETE
       ========================== */
    SET @SQL = '
CREATE OR ALTER TRIGGER ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME('trg_Audit_Delete_' + @TableName) + '
ON ' + QUOTENAME(@SchemaName) + '.' + QUOTENAME(@TableName) + '
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.TblAuditoria (usuario, accion, hora)
    VALUES (
        SUSER_SNAME(),
        ''DELETE en tabla ' + @SchemaName + '.' + @TableName + ''',
        SYSDATETIME()
    );
END;
';

    EXEC sp_executesql @SQL;

    FETCH NEXT FROM cursor_tablas 
    INTO @SchemaName, @TableName;
END;

CLOSE cursor_tablas;
DEALLOCATE cursor_tablas;
GO

SELECT 
    id,
    usuario,
    accion,
    hora
FROM dbo.TblAuditoria
ORDER BY hora DESC;