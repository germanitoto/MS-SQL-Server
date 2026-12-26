:ON ERROR EXIT
USE BookStoreDB;
GO
CREATE TABLE dbo.AuditLog(
 EventID int IDENTITY PRIMARY KEY, EventTime datetime2 DEFAULT SYSDATETIME(),
 EventType nvarchar(50), ObjectName nvarchar(128), Details nvarchar(250)
);
GO
CREATE TRIGGER dbo.trOrdersInsert ON dbo.Orders AFTER INSERT AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.AuditLog(EventType,ObjectName,Details)
 SELECT 'INSERT','Orders',CONCAT(OrderID,N' / ',CustomerName) FROM inserted;
END;
GO
CREATE TRIGGER dbo.trBooksUpdate ON dbo.Books AFTER UPDATE AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.AuditLog(EventType,ObjectName,Details)
 SELECT 'UPDATE','Books',CONCAT(i.BookID,N' / ',d.Price,N' -> ',i.Price)
 FROM inserted i JOIN deleted d ON d.BookID=i.BookID WHERE i.Price<>d.Price;
END;
GO
CREATE TRIGGER dbo.trPromoDelete ON dbo.Promocodes AFTER DELETE AS
BEGIN
 SET NOCOUNT ON;
 INSERT dbo.AuditLog(EventType,ObjectName,Details)
 SELECT 'DELETE','Promocodes',Code FROM deleted;
END;
GO
CREATE TRIGGER trCreateTable ON DATABASE FOR CREATE_TABLE AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @e xml=EVENTDATA();
 INSERT dbo.AuditLog(EventType,ObjectName,Details)
 VALUES ('CREATE_TABLE',@e.value('(/EVENT_INSTANCE/ObjectName)[1]','nvarchar(128)'),USER_NAME());
END;
GO
-- Защищаем только тестовую таблицу, не мешая другим работам.
CREATE TRIGGER trProtectTable ON DATABASE FOR ALTER_TABLE,DROP_TABLE AS
BEGIN
 DECLARE @e xml=EVENTDATA();
 IF @e.value('(/EVENT_INSTANCE/ObjectName)[1]','nvarchar(128)')=N'ProtectedDemo'
 AND @e.value('(/EVENT_INSTANCE/SchemaName)[1]','nvarchar(128)')=N'dbo'
 BEGIN
    ROLLBACK TRANSACTION;
    PRINT N'Изменение ProtectedDemo отменено триггером';
 END;
END;
GO
CREATE TABLE dbo.ProtectedDemo(ID int PRIMARY KEY);
GO
SET XACT_ABORT ON;
BEGIN TRAN;
INSERT dbo.Orders VALUES (10,'20261010',N'Артём'),(11,'20261011',N'Ольга');
UPDATE dbo.Books SET Price=Price+10 WHERE BookID IN (1,2);
DELETE FROM dbo.Promocodes WHERE Code='BOOK15';
SELECT * FROM dbo.AuditLog ORDER BY EventID;
ROLLBACK;
SELECT name,is_disabled FROM sys.triggers WHERE name LIKE 'tr%';
