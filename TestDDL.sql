-- Запуск отдельно. Сначала убедиться, что защитный триггер включён.
USE BookStoreDB;
GO
IF EXISTS(SELECT 1 FROM sys.triggers WHERE name='trProtectTable' AND is_disabled=0)
BEGIN
 BEGIN TRAN;
 ALTER TABLE dbo.ProtectedDemo ADD Note int;
 IF @@TRANCOUNT>0 ROLLBACK;
END;
GO
-- После ожидаемой ошибки 3609 выполнить этот SELECT отдельно.
SELECT OBJECT_ID('dbo.ProtectedDemo') AS [Таблица], COL_LENGTH('dbo.ProtectedDemo','Note') AS [Столбец];
