:ON ERROR EXIT
USE BookStoreDB;
GO
CREATE OR ALTER VIEW dbo.vCatalog AS
 SELECT BookID,Title,AuthorID,Price FROM dbo.Books WHERE Price>0 WITH CHECK OPTION;
GO
CREATE OR ALTER VIEW dbo.vOrderSummary AS
 SELECT o.OrderID,o.CustomerName,o.OrderDate,SUM(d.Qty) AS Qty,SUM(d.Qty*d.UnitPrice) AS Amount
 FROM dbo.Orders o JOIN dbo.OrderDetails d ON d.OrderID=o.OrderID
 GROUP BY o.OrderID,o.CustomerName,o.OrderDate;
GO
CREATE OR ALTER VIEW dbo.vAuthorStats AS
 SELECT a.AuthorID,a.FullName,COUNT(DISTINCT b.BookID) AS Titles,
 COUNT(DISTINCT d.OrderID) AS OrdersCount,COALESCE(SUM(d.Qty*d.UnitPrice),0) AS Revenue
 FROM dbo.Authors a LEFT JOIN dbo.Books b ON b.AuthorID=a.AuthorID
 LEFT JOIN dbo.OrderDetails d ON d.BookID=b.BookID GROUP BY a.AuthorID,a.FullName;
GO
SELECT name FROM sys.views WHERE name IN ('vCatalog','vOrderSummary','vAuthorStats');
SELECT * FROM dbo.vCatalog ORDER BY BookID;
SELECT * FROM dbo.vOrderSummary ORDER BY OrderID;
SELECT * FROM dbo.vAuthorStats ORDER BY Revenue DESC;
SET XACT_ABORT ON;
BEGIN TRAN;
INSERT dbo.vCatalog VALUES (99,N'Пробная запись',1,300);
UPDATE dbo.vCatalog SET Price=325 WHERE BookID=99;
SELECT * FROM dbo.Books WHERE BookID=99;
DELETE FROM dbo.vCatalog WHERE BookID=99;
SELECT COUNT(*) AS [Осталось] FROM dbo.Books WHERE BookID=99;
ROLLBACK;
