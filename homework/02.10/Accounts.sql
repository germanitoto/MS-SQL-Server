:ON ERROR EXIT
USE GS_College;
GO
CREATE TABLE dbo.Accounts(AccountId int PRIMARY KEY, OwnerName nvarchar(60) NOT NULL,
 Balance decimal(14,2) NOT NULL CHECK(Balance>=0));
INSERT dbo.Accounts VALUES (1,N'Иван',5000),(2,N'Анна',3000),(3,N'Алексей',7000);
CREATE TABLE dbo.TransferLog(FromId int REFERENCES dbo.Accounts,ToId int REFERENCES dbo.Accounts,
 Amount decimal(14,2) NOT NULL CHECK(Amount>0));
CREATE TABLE dbo.Products(ProductID int PRIMARY KEY, Stock int NOT NULL CHECK(Stock>=0));
INSERT dbo.Products VALUES(1,10);
GO
-- 1. Перевод 1000 рублей. Обе проводки фиксируются вместе.
SET XACT_ABORT ON;
BEGIN TRAN;
UPDATE dbo.Accounts SET Balance=Balance-1000 WHERE AccountId=1;
UPDATE dbo.Accounts SET Balance=Balance+1000 WHERE AccountId=2;
INSERT dbo.TransferLog VALUES(1,2,1000);
COMMIT;
SELECT * FROM dbo.Accounts ORDER BY AccountId;

-- 1-2. Сначала зачисление, затем заведомо невозможное списание.
-- При OFF транзакцию можно продолжить, при ON она непригодна для COMMIT.
DECLARE @test int=0;
WHILE @test<2
BEGIN
 IF @test=0 SET XACT_ABORT OFF ELSE SET XACT_ABORT ON;
 BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.Accounts SET Balance=Balance+9000 WHERE AccountId=2;
    UPDATE dbo.Accounts SET Balance=Balance-9000 WHERE AccountId=1;
    COMMIT;
 END TRY
 BEGIN CATCH
    SELECT @test AS [XACT_ABORT],ERROR_NUMBER() AS [Код],ERROR_MESSAGE() AS [Ошибка],
           XACT_STATE() AS [Состояние до отката];
    IF @@TRANCOUNT>0 ROLLBACK;
    IF ERROR_NUMBER()<>547 THROW;
 END CATCH;
 SELECT * FROM dbo.Accounts ORDER BY AccountId;
 SET @test+=1;
END;

-- 3. Сохраняем промежуточный результат после списания.
SET XACT_ABORT OFF;
BEGIN TRY
 BEGIN TRAN;
 UPDATE dbo.Accounts SET Balance=Balance-500 WHERE AccountId=1;
 SAVE TRANSACTION SavePoint1;
 BEGIN TRAN;
 UPDATE dbo.Accounts SET Balance=Balance+500 WHERE AccountId=2;
 COMMIT; -- уменьшает @@TRANCOUNT, но не фиксирует внешний перевод
 INSERT dbo.TransferLog VALUES(1,2,-500);
 COMMIT;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>547 OR XACT_STATE()<>1
 BEGIN
    IF @@TRANCOUNT>0 ROLLBACK;
    THROW;
 END;
 SELECT @@TRANCOUNT AS [До];
 ROLLBACK TRANSACTION SavePoint1;
 SELECT @@TRANCOUNT AS [После],AccountId,Balance FROM dbo.Accounts ORDER BY AccountId;
 -- Нельзя оставлять списание без зачисления.
 ROLLBACK;
END CATCH;
SELECT SUM(Balance) AS [Итог] FROM dbo.Accounts;
IF (SELECT SUM(Balance) FROM dbo.Accounts)<>15000 THROW 51002,N'Баланс нарушен',1;
