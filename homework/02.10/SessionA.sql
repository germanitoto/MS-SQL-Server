:ON ERROR EXIT
USE GS_College;
GO
-- Пока окно A ждёт, запустить SessionB.sql в другом окне.
SET XACT_ABORT ON;
BEGIN TRAN;
UPDATE dbo.Products SET Stock=7 WHERE ProductID=1;
SELECT Stock AS [До отката] FROM dbo.Products WHERE ProductID=1;
WAITFOR DELAY '00:00:45';
ROLLBACK;
SELECT Stock AS [После отката] FROM dbo.Products WHERE ProductID=1;
