:ON ERROR EXIT
USE GS_College;
GO
-- Только отдельный учебный SQL Server под администратором, новое окно SSMS.
-- Все изменения откатываются. Коллизия имён прерывает работу.
IF @@TRANCOUNT<>0 OR (@@OPTIONS & 2)<>0 THROW 51000,N'Откройте новое окно',1;
SET XACT_ABORT ON;
DECLARE @impersonating bit=0;
BEGIN TRY
 BEGIN TRAN;
 -- 1. Политика пароля. До отката логин отключён.
 CREATE LOGIN TestUser01 WITH PASSWORD='P@ssw0rd123!',CHECK_POLICY=ON,CHECK_EXPIRATION=OFF;
 ALTER LOGIN TestUser01 DISABLE;
 SELECT name,is_policy_checked,is_expiration_checked,is_disabled FROM sys.sql_logins WHERE name='TestUser01';

 -- 2. См. ../14.10/Windows.sql. Запускается отдельно на Windows.
 -- 3. Пользователь без серверной аутентификации.
 CREATE USER AppServiceUser WITHOUT LOGIN;
 SELECT name,authentication_type_desc FROM sys.database_principals WHERE name='AppServiceUser';
 EXECUTE AS USER='AppServiceUser';
 SET @impersonating=1;
 SELECT USER_NAME() AS [Контекст БД],ORIGINAL_LOGIN() AS [Исходный логин];
 REVERT;
 SET @impersonating=0;

 -- 4. Обязательная смена пароля при первом входе.
 CREATE LOGIN TempUser WITH PASSWORD='Qz7!kX4%pR8#fD2' MUST_CHANGE,CHECK_POLICY=ON,CHECK_EXPIRATION=ON;
 ALTER LOGIN TempUser DISABLE;
 SELECT LOGINPROPERTY('TempUser','IsMustChange') AS [Нужна смена],
 LOGINPROPERTY('TempUser','IsExpired') AS [Истёк по времени];

 -- 5. Серверные и локальные субъекты.
 SELECT name,type_desc,is_disabled FROM sys.server_principals WHERE type IN ('S','U','G','E','X') ORDER BY name;
 SELECT name,type_desc,authentication_type_desc FROM sys.database_principals
 WHERE type IN ('S','U','G','E','X','A','C','K') ORDER BY name;

 -- 6. Временное членство в фиксированной серверной роли.
 ALTER SERVER ROLE securityadmin ADD MEMBER TestUser01;
 SELECT IS_SRVROLEMEMBER('securityadmin','TestUser01') AS [В securityadmin];

 -- 7-8. Собственная роль и список членств заданного логина.
 USE master;
 CREATE SERVER ROLE CustomServerRole;
 GRANT ALTER ANY LOGIN TO CustomServerRole;
 ALTER SERVER ROLE CustomServerRole ADD MEMBER TestUser01;
 DECLARE @login sysname=N'TestUser01';
 SELECT m.name AS [Логин],r.name AS [Роль] FROM sys.server_role_members rm
 JOIN sys.server_principals r ON r.principal_id=rm.role_principal_id
 JOIN sys.server_principals m ON m.principal_id=rm.member_principal_id WHERE m.name=@login;

 -- 9. Убираем фиксированную роль до проверки, чтобы изолировать эффект GRANT.
 ALTER SERVER ROLE securityadmin DROP MEMBER TestUser01;
 USE master;
 EXECUTE AS LOGIN='TestUser01';
 SET @impersonating=1;
 SELECT permission_name FROM sys.fn_my_permissions(NULL,'SERVER') WHERE permission_name='ALTER ANY LOGIN';
 REVERT;
 SET @impersonating=0;
 ALTER SERVER ROLE CustomServerRole DROP MEMBER TestUser01;
 DROP SERVER ROLE CustomServerRole;
 SELECT IS_SRVROLEMEMBER('securityadmin','TestUser01') AS [Остался в securityadmin],
 (SELECT principal_id FROM sys.server_principals WHERE name='CustomServerRole') AS [Идентификатор удалённой роли];
 USE GS_College;

 -- 10. Участник роли чтения. Проверка эффективных разрешений без записи.
 CREATE USER JohnDoe WITHOUT LOGIN;
 ALTER ROLE db_datareader ADD MEMBER JohnDoe;
 EXECUTE AS USER='JohnDoe';
 SET @impersonating=1;
 SELECT TOP (1) * FROM dbo.STUDENT ORDER BY IDStudent;
 SELECT HAS_PERMS_BY_NAME('dbo.STUDENT','OBJECT','SELECT') AS [Чтение],
 HAS_PERMS_BY_NAME('dbo.STUDENT','OBJECT','INSERT') AS [Вставка],
 HAS_PERMS_BY_NAME('dbo.STUDENT','OBJECT','UPDATE') AS [Изменение];
 REVERT;
 SET @impersonating=0;

 -- 11. Убираем широкое чтение перед выдачей точечных прав.
 ALTER ROLE db_datareader DROP MEMBER JohnDoe;
 CREATE ROLE SalesRole;
 GRANT SELECT,INSERT,UPDATE ON OBJECT::dbo.STUDENT TO SalesRole;
 ALTER ROLE SalesRole ADD MEMBER JohnDoe;
 EXECUTE AS USER='JohnDoe';
 SET @impersonating=1;
 SELECT permission_name FROM sys.fn_my_permissions('dbo.STUDENT','OBJECT');
 SELECT HAS_PERMS_BY_NAME('dbo.STUDENT','OBJECT','DELETE') AS [Удаление];
 REVERT;
 SET @impersonating=0;

 -- 12. Запрет на одну таблицу при разрешении на схему.
 EXEC(N'CREATE SCHEMA Sales AUTHORIZATION dbo');
 CREATE TABLE Sales.CreditCard(CardID int PRIMARY KEY);
 CREATE TABLE Sales.Invoice(InvoiceID int PRIMARY KEY);
 CREATE USER RestrictedUser WITHOUT LOGIN;
 GRANT SELECT ON SCHEMA::Sales TO RestrictedUser;
 DENY SELECT ON OBJECT::Sales.CreditCard TO RestrictedUser;
 EXECUTE AS USER='RestrictedUser';
 SET @impersonating=1;
 SELECT HAS_PERMS_BY_NAME('Sales.Invoice','OBJECT','SELECT') AS [Счета],
 HAS_PERMS_BY_NAME('Sales.CreditCard','OBJECT','SELECT') AS [Карты];
 REVERT;
 SET @impersonating=0;

 -- 13. Право EXECUTE на одну процедуру.
 EXEC(N'CREATE PROCEDURE dbo.uspGetEmployeeManagers AS
 SELECT 101 AS EmployeeID, 10 AS ManagerID;');
 GRANT EXECUTE ON OBJECT::dbo.uspGetEmployeeManagers TO AppServiceUser;
 EXECUTE AS USER='AppServiceUser';
 SET @impersonating=1;
 EXEC dbo.uspGetEmployeeManagers;
 SELECT HAS_PERMS_BY_NAME('dbo.uspGetEmployeeManagers','OBJECT','EXECUTE') AS [Разрешённая],
 HAS_PERMS_BY_NAME('dbo.usp_StudentsInOutDiff','OBJECT','EXECUTE') AS [Другая];
 REVERT;
 SET @impersonating=0;
 ROLLBACK;
END TRY
BEGIN CATCH
 IF @impersonating=1 REVERT;
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;
