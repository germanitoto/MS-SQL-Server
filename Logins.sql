:ON ERROR EXIT
USE GS_College;
GO
-- 13. Только на отдельном учебном экземпляре. Слабый пароль не сохраняется.
SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRAN;
 CREATE LOGIN GS_Demo14 WITH PASSWORD='abc',CHECK_POLICY=OFF,CHECK_EXPIRATION=OFF;
 ALTER LOGIN GS_Demo14 DISABLE;
 SELECT name,is_policy_checked,is_expiration_checked,is_disabled
 FROM sys.sql_logins WHERE name=N'GS_Demo14';
 CREATE USER GS_Reader14 FOR LOGIN GS_Demo14;
 CREATE ROLE GS_Books14;
 GRANT SELECT ON dbo.STUDENT TO GS_Books14;
 ALTER ROLE GS_Books14 ADD MEMBER GS_Reader14;
 SELECT USER_NAME(role_principal_id) AS [Роль],USER_NAME(member_principal_id) AS [Участник]
 FROM sys.database_role_members WHERE member_principal_id=USER_ID(N'GS_Reader14');
 ROLLBACK;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;
GO
-- 14. Общий сценарий создания Windows-логина находится в Windows.sql.
-- 15. sp_addlogin не допускает пользовательскую транзакцию.
-- Создаём уникальное имя и случайный пароль, удаляем только созданный логин.
USE master;
GO
IF @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0 THROW 51000,N'Нужно новое окно без транзакций',1;
DECLARE @login sysname=CONCAT('GS_Legacy_',REPLACE(CONVERT(varchar(36),NEWID()),'-','')),
 @pwd sysname=CONCAT('Ax9!',CONVERT(varchar(48),CRYPT_GEN_RANDOM(24),2)),
 @rc int,@made bit=0,@drop nvarchar(300);
SET @drop=N'DROP LOGIN '+QUOTENAME(@login);
BEGIN TRY
 EXEC @rc=master.dbo.sp_addlogin @loginame=@login,@passwd=@pwd,@defdb='GS_College';
 IF @rc<>0 THROW 51000,N'Логин не создан',1;
 SET @made=1;
 SELECT name,default_database_name FROM sys.sql_logins WHERE name=@login;
 EXEC(@drop);
END TRY
BEGIN CATCH
 IF @made=1 AND SUSER_ID(@login) IS NOT NULL EXEC(@drop);
 THROW;
END CATCH;
