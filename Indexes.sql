:ON ERROR EXIT
USE GS_College;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
-- Шесть десятичных разрядов дают ровно миллион разных номеров.
WITH D(n) AS (SELECT n FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n))
SELECT a.n+10*b.n+100*c.n+1000*d.n+10000*e.n+100000*f.n AS n
INTO #Nums FROM D a CROSS JOIN D b CROSS JOIN D c CROSS JOIN D d CROSS JOIN D e CROSS JOIN D f;
CREATE UNIQUE CLUSTERED INDEX IX_Num ON #Nums(n);
CREATE TABLE dbo.Orders(OrderID int PRIMARY KEY CLUSTERED,CustomerID int,OrderDate date,TotalAmount decimal(12,2));
INSERT dbo.Orders SELECT n+1,n%10000+1,DATEADD(day,((n/10000)*17+n%10000)%730,'20230101'),10+n%7000 FROM #Nums;
CREATE INDEX IX_Plain ON dbo.Orders(CustomerID,OrderDate);
CREATE INDEX IX_Cover ON dbo.Orders(CustomerID,OrderDate) INCLUDE(TotalAmount);
CREATE TABLE dbo.Sales(SaleID int PRIMARY KEY,RegionID int,SaleDate date);
INSERT dbo.Sales SELECT n+1,(n/366)%20+1,DATEADD(day,n%366,'20240101') FROM #Nums WHERE n<800000;
CREATE INDEX IX_1 ON dbo.Sales(RegionID,SaleDate);
CREATE INDEX IX_2 ON dbo.Sales(SaleDate,RegionID);
CREATE TABLE dbo.LogHeap(LogID int,LogDate date,MessageText char(100));
INSERT dbo.LogHeap SELECT n+1,DATEADD(day,n%730,'20240101'),CONCAT('Event ',n) FROM #Nums WHERE n<300000;
SELECT * INTO dbo.LogClustered FROM dbo.LogHeap;
CREATE CLUSTERED INDEX IX_LogDate ON dbo.LogClustered(LogDate);
DROP TABLE #Nums;
GO
-- Включить фактический план (Ctrl+M). Этот пакет можно повторять для прогретого кэша.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
DECLARE @id int=42,@date date='20240101';
-- 6. INCLUDE. OrderID уже входит в индекс как ключ кластеризации.
SELECT OrderID,CustomerID,OrderDate,TotalAmount FROM dbo.Orders WITH(INDEX(IX_Plain))
WHERE CustomerID=@id AND OrderDate>=@date OPTION(RECOMPILE);
SELECT OrderID,CustomerID,OrderDate,TotalAmount FROM dbo.Orders WITH(INDEX(IX_Cover))
WHERE CustomerID=@id AND OrderDate>=@date OPTION(RECOMPILE);
-- 7. Сравниваем каждый запрос на обоих индексах.
SELECT * FROM dbo.Sales WITH(INDEX(IX_1)) WHERE RegionID=5 AND SaleDate='20240115';
SELECT * FROM dbo.Sales WITH(INDEX(IX_2)) WHERE RegionID=5 AND SaleDate='20240115';
SELECT * FROM dbo.Sales WITH(INDEX(IX_1)) WHERE SaleDate='20240115';
SELECT * FROM dbo.Sales WITH(INDEX(IX_2)) WHERE SaleDate='20240115';
-- 8. Диапазон из 31 дня. Тип date не содержит времени.
SELECT * FROM dbo.LogHeap WHERE LogDate BETWEEN '20240101' AND '20240131';
SELECT * FROM dbo.LogClustered WHERE LogDate BETWEEN '20240101' AND '20240131';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
