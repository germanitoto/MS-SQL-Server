:ON ERROR EXIT
USE GS_Class;
GO
-- Создание логинов и sp_addlogin выполнены в ДЗ 14.10.
-- Проверка членства и эффективных прав созданного пользователя.
SET XACT_ABORT ON;
BEGIN TRAN;
CREATE USER GS_ClassReader WITHOUT LOGIN;
CREATE ROLE GS_Teachers;
GRANT SELECT ON dbo.Student TO GS_Teachers;
ALTER ROLE GS_Teachers ADD MEMBER GS_ClassReader;
EXECUTE AS USER='GS_ClassReader';
SELECT USER_NAME() AS DbUser,IS_ROLEMEMBER('GS_Teachers') AS Membership,
 HAS_PERMS_BY_NAME('dbo.Student','OBJECT','SELECT') AS CanRead,
 HAS_PERMS_BY_NAME('dbo.Student','OBJECT','UPDATE') AS CanEdit;
REVERT;
ROLLBACK;
