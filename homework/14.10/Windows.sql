:ON ERROR EXIT
USE GS_College;
GO
-- 14.10, слайд 14 и 16.10, задание 2. Задать существующую тестовую учётку Windows.
DECLARE @account sysname=N'';
IF NULLIF(@account,N'') IS NULL
BEGIN
 PRINT N'Укажите имя в формате ИМЯ-ПК\Пользователь в переменной @account.';
 RETURN;
END;
DECLARE @quoted nvarchar(258)=QUOTENAME(@account);
SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRAN;
 IF NOT EXISTS(SELECT 1 FROM sys.server_principals WHERE name=@account)
    EXEC(N'CREATE LOGIN '+@quoted+N' FROM WINDOWS');
 IF NOT EXISTS(SELECT 1 FROM sys.server_principals WHERE name=@account AND type='U')
    THROW 51000,N'Требуется пользователь Windows',1;
 EXEC(N'CREATE USER GS_WindowsReader FOR LOGIN '+@quoted);
 ALTER ROLE db_datareader ADD MEMBER GS_WindowsReader;
 SELECT sp.name AS [Логин],dp.name AS [Пользователь],IS_ROLEMEMBER('db_datareader',dp.name) AS [Чтение]
 FROM sys.database_principals dp JOIN sys.server_principals sp ON sp.sid=dp.sid
 WHERE dp.name='GS_WindowsReader';
 ROLLBACK;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;
