:ON ERROR EXIT
USE master;
GO
IF DB_ID(N'BookStoreDB') IS NOT NULL THROW 51000,N'BookStoreDB уже существует. Используйте чистый учебный экземпляр.',1;
GO
CREATE DATABASE BookStoreDB;
GO
USE BookStoreDB;
GO
SET XACT_ABORT ON;
BEGIN TRAN;
CREATE TABLE dbo.Authors(
 AuthorID int PRIMARY KEY, FullName nvarchar(90) NOT NULL, Country nvarchar(40) NOT NULL
);
CREATE TABLE dbo.Books(
 BookID int PRIMARY KEY, AuthorID int NOT NULL REFERENCES dbo.Authors(AuthorID),
 Title nvarchar(120) NOT NULL, Price decimal(10,2) NOT NULL CHECK(Price>0)
);
CREATE TABLE dbo.Orders(
 OrderID int PRIMARY KEY, OrderDate date NOT NULL, CustomerName nvarchar(90) NOT NULL
);
CREATE TABLE dbo.OrderDetails(
 OrderID int REFERENCES dbo.Orders(OrderID), BookID int REFERENCES dbo.Books(BookID),
 Qty int NOT NULL CHECK(Qty>0), UnitPrice decimal(10,2) NOT NULL CHECK(UnitPrice>0),
 PRIMARY KEY(OrderID,BookID)
);
-- Промокоды до активации хранятся отдельно.
CREATE TABLE dbo.Promocodes(
 Code varchar(20) PRIMARY KEY, DiscountPct tinyint NOT NULL CHECK(DiscountPct BETWEEN 1 AND 100),
 ValidUntil date NOT NULL
);
INSERT dbo.Authors VALUES (1,N'Аркадий и Борис Стругацкие',N'СССР'),(2,N'Рэй Брэдбери',N'США'),(3,N'Осаму Дадзай',N'Япония');
INSERT dbo.Books VALUES (1,1,N'Пикник на обочине',550),(2,1,N'Трудно быть богом',480),
 (3,2,N'Марсианские хроники',650),(4,3,N'Закат',420);
INSERT dbo.Orders VALUES (1,'20260902',N'Илья'),(2,'20260912',N'Анна'),(3,'20261001',N'Илья');
INSERT dbo.OrderDetails VALUES (1,1,2,550),(1,3,1,650),(2,2,1,480),(2,4,1,420),(3,3,2,650),(3,1,1,550);
INSERT dbo.Promocodes VALUES ('READ10',10,'20261231'),('BOOK15',15,'20270131');
COMMIT;
SELECT TOP (1) * FROM dbo.Authors ORDER BY AuthorID;
SELECT TOP (1) * FROM dbo.Books ORDER BY BookID;
SELECT TOP (1) * FROM dbo.Orders ORDER BY OrderID;
SELECT TOP (1) * FROM dbo.OrderDetails ORDER BY OrderID,BookID;
SELECT TOP (1) * FROM dbo.Promocodes ORDER BY Code;
SELECT o.OrderID, o.CustomerName, SUM(d.Qty*d.UnitPrice) AS [Сумма]
FROM dbo.Orders o JOIN dbo.OrderDetails d ON d.OrderID=o.OrderID
GROUP BY o.OrderID,o.CustomerName ORDER BY o.OrderID;
