:ON ERROR EXIT
USE GS_Class;
GO
SET NOCOUNT ON;
WITH D(n) AS (SELECT * FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n))
SELECT a.n+10*b.n+100*c.n+1000*d.n+10000*e.n+100000*f.n+1 AS n INTO #Numbers
FROM D a CROSS JOIN D b CROSS JOIN D c CROSS JOIN D d CROSS JOIN D e CROSS JOIN D f WHERE f.n<5;
CREATE TABLE dbo.Products(ProductID int NOT NULL,Name nvarchar(80),Price decimal(10,2));
INSERT dbo.Products SELECT n,CONCAT(N'Товар-',n),n%5000+100 FROM #Numbers WHERE n<=100000;
CREATE TABLE dbo.Orders(OrderID int PRIMARY KEY,OrderDate date,Amount decimal(12,2));
INSERT dbo.Orders SELECT n,DATEADD(day,n%365,'20260101'),n%10000 FROM #Numbers;
CREATE TABLE dbo.Users(UserID int PRIMARY KEY,Gender char(1),Email varchar(100),FullName nvarchar(70));
INSERT dbo.Users SELECT n,IIF(n%2=0,'M','F'),CONCAT('user',n,'@test.com'),CONCAT(N'Клиент ',n)
FROM #Numbers WHERE n<=200000;
DROP TABLE #Numbers;
GO
-- Ctrl+M перед выполнением. Сравнить планы и логические чтения.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
-- 1. Куча и кластеризованная таблица
SELECT * FROM dbo.Products WHERE ProductID=50000;
CREATE CLUSTERED INDEX CX_Product ON dbo.Products(ProductID);
SELECT * FROM dbo.Products WHERE ProductID=50000;
-- 2. За ценой приходится обращаться к кластеризованному индексу.
CREATE INDEX IX_ProductName ON dbo.Products(Name);
SELECT ProductID,Name,Price FROM dbo.Products WHERE Name=N'Товар-777';
CREATE INDEX IX_ProductName ON dbo.Products(Name) INCLUDE(Price) WITH(DROP_EXISTING=ON);
SELECT ProductID,Name,Price FROM dbo.Products WHERE Name=N'Товар-777';
-- 3. Одна строка, диапазон и все строки
SELECT * FROM dbo.Orders WHERE OrderID=100;
SELECT * FROM dbo.Orders WHERE OrderID>100 AND OrderID<200;
SELECT * FROM dbo.Orders WHERE OrderID>0;
-- 4. Половина пользователей и один пользователь
CREATE INDEX IX_Gender ON dbo.Users(Gender);
CREATE INDEX IX_Email ON dbo.Users(Email);
SELECT * FROM dbo.Users WHERE Gender='M';
SELECT * FROM dbo.Users WHERE Email='user777@test.com';
SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
