:ON ERROR EXIT
USE GS_Class;
GO
CREATE OR ALTER TRIGGER dbo.trg_AfterStudentInsert ON dbo.Student AFTER INSERT AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @names nvarchar(max);
 SELECT @names=STRING_AGG(CONVERT(nvarchar(max),[Name]),N', ') WITHIN GROUP (ORDER BY IDStudent) FROM inserted;
 IF @names IS NOT NULL PRINT CONCAT(N'Зачислены в группу: ',@names);
END;
GO
SET XACT_ABORT ON;
BEGIN TRAN;
INSERT dbo.Student(IDGroup,[Name],BDay,AdmissionYear,Email) VALUES
(1,N'Иванов Иван','20050101',2024,'ivan@example.org'),(1,N'Левина Вера','20050202',2024,'vera@example.org');
SELECT [Name],BDay FROM dbo.Student WHERE Email IN ('ivan@example.org','vera@example.org');
ROLLBACK;
