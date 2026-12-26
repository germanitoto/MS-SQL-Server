:ON ERROR EXIT
-- Смольников Герман, 9/3-РПО-24/2. Включить фактический план Ctrl+M.
USE master;
GO
IF DB_ID('IndexDemo') IS NOT NULL THROW 51000,N'IndexDemo уже существует. Нужен чистый экземпляр.',1;
GO
CREATE DATABASE IndexDemo;
GO
USE IndexDemo;
GO
CREATE TABLE dbo.Customers(
 CustomerID int IDENTITY(1,1) NOT NULL,Email nvarchar(100) NOT NULL,
 LastName nvarchar(50) NOT NULL,FirstName nvarchar(50) NOT NULL,
 City nvarchar(50) NOT NULL,RegistrationDate date NOT NULL,Notes nvarchar(500)
);
WITH D(n) AS (SELECT * FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) v(n)),
Numbers AS (
 SELECT 1+a.n+b.n*10+c.n*100+d.n*1000+e.n*10000 AS n
 FROM D a CROSS JOIN D b CROSS JOIN D c CROSS JOIN D d CROSS JOIN D e WHERE e.n<5
)
INSERT dbo.Customers(Email,LastName,FirstName,City,RegistrationDate,Notes)
SELECT CONCAT('user',n,'@example.com'),CONCAT('Last',n%1000),CONCAT('First',n%500),
 CHOOSE(1+n%5,N'Москва',N'Санкт-Петербург',N'Новосибирск',N'Екатеринбург',N'Казань'),
 DATEADD(day,n%3650,'20150101'),REPLICATE(N'A',500)
FROM Numbers ORDER BY n;
SELECT COUNT(*) AS TotalRows FROM dbo.Customers;
GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
-- 1. Без индексов поиск требует просмотра кучи.
SELECT CustomerID,Email,LastName FROM dbo.Customers WHERE Email=N'user12345@example.com';
SELECT CustomerID,Email FROM dbo.Customers WHERE CustomerID BETWEEN 10000 AND 10100;
SELECT * FROM dbo.Customers WHERE City=N'Москва';
-- 2. Поиск по ключу и чтение диапазона.
CREATE CLUSTERED INDEX CIX_Customers_CustomerID ON dbo.Customers(CustomerID);
SELECT CustomerID,Email,LastName FROM dbo.Customers WHERE CustomerID=12345;
SELECT CustomerID,Email FROM dbo.Customers WHERE CustomerID BETWEEN 10000 AND 10100;
-- 3. Сравнить наличие Key Lookup до и после добавления фамилии.
CREATE INDEX NCIX_Customers_Email ON dbo.Customers(Email);
SELECT CustomerID,Email,LastName FROM dbo.Customers WHERE Email=N'user12345@example.com';
CREATE INDEX NCIX_Customers_Email ON dbo.Customers(Email) INCLUDE(LastName) WITH(DROP_EXISTING=ON);
SELECT CustomerID,Email,LastName FROM dbo.Customers WHERE Email=N'user12345@example.com';
-- 4. Москва занимает 20 процентов строк. Для SELECT * оптимизатор может выбрать сканирование.
CREATE INDEX NCIX_Customers_City ON dbo.Customers(City);
SELECT * FROM dbo.Customers WHERE City=N'Москва';
GO
-- 5. Одинаковая партия. Откат сохраняет размер таблицы, IDENTITY продолжает расти.
SELECT TOP(1000) CONCAT('new',CustomerID,'@test.com') AS Email,LastName,FirstName,City,RegistrationDate,Notes
INTO #Batch FROM dbo.Customers ORDER BY CustomerID;
SET XACT_ABORT ON;
PRINT N'Два некластеризованных индекса и кластеризованный';
BEGIN TRAN;
INSERT dbo.Customers(Email,LastName,FirstName,City,RegistrationDate,Notes) SELECT * FROM #Batch;
ROLLBACK;
DROP INDEX NCIX_Customers_Email ON dbo.Customers;
DROP INDEX NCIX_Customers_City ON dbo.Customers;
PRINT N'Только кластеризованный индекс';
BEGIN TRAN;
INSERT dbo.Customers(Email,LastName,FirstName,City,RegistrationDate,Notes) SELECT * FROM #Batch;
ROLLBACK;
DROP TABLE #Batch;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
-- 6. Восстановление индексов и проверка свойств
CREATE INDEX NCIX_Customers_Email ON dbo.Customers(Email) INCLUDE(LastName);
CREATE INDEX NCIX_Customers_City ON dbo.Customers(City);
EXEC sys.sp_helpindex N'dbo.Customers';
SELECT name,INDEXPROPERTY(object_id,name,'IsClustered') AS IsClustered,
 INDEXPROPERTY(object_id,name,'IndexDepth') AS IndexDepth,
 INDEXPROPERTY(object_id,name,'IsUnique') AS IsUnique
FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Customers');
SELECT COUNT(*) AS FinalRows FROM dbo.Customers;
