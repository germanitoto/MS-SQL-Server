:ON ERROR EXIT
USE BookStoreDB;
GO
CREATE OR ALTER VIEW dbo.vBookSales AS
 SELECT a.FullName AS [Автор], MONTH(o.OrderDate) AS [Месяц], SUM(d.Qty) AS [Экземпляры],
 SUM(d.Qty*d.UnitPrice) AS [Выручка]
 FROM dbo.Authors a JOIN dbo.Books b ON b.AuthorID=a.AuthorID
 JOIN dbo.OrderDetails d ON d.BookID=b.BookID JOIN dbo.Orders o ON o.OrderID=d.OrderID
 WHERE o.OrderDate>='20260101' AND o.OrderDate<'20270101'
 GROUP BY a.AuthorID,a.FullName,MONTH(o.OrderDate);
GO
SELECT * FROM dbo.vBookSales ORDER BY [Выручка] DESC,[Автор],[Месяц];

-- Детализация
SELECT ISNULL([Автор],N'Все авторы') AS [Автор],
 ISNULL(CONVERT(nvarchar(10),[Месяц]),N'Все месяцы') AS [Месяц],
 SUM([Экземпляры]) AS [Штук], SUM([Выручка]) AS [Рублей]
FROM dbo.vBookSales
GROUP BY [Автор],[Месяц]
ORDER BY 1,2;

-- Итоги по авторам и общий
SELECT ISNULL([Автор],N'Все авторы') AS [Автор],
 ISNULL(CONVERT(nvarchar(10),[Месяц]),N'Все месяцы') AS [Месяц],
 SUM([Экземпляры]) AS [Штук], SUM([Выручка]) AS [Рублей]
FROM dbo.vBookSales
GROUP BY ROLLUP([Автор],[Месяц])
ORDER BY 1,2;

-- Все комбинации
SELECT ISNULL([Автор],N'Все авторы') AS [Автор],
 ISNULL(CONVERT(nvarchar(10),[Месяц]),N'Все месяцы') AS [Месяц],
 SUM([Экземпляры]) AS [Штук], SUM([Выручка]) AS [Рублей]
FROM dbo.vBookSales
GROUP BY CUBE([Автор],[Месяц])
ORDER BY 1,2;

-- Только по авторам и по месяцам
SELECT ISNULL([Автор],N'Все авторы') AS [Автор],
 ISNULL(CONVERT(nvarchar(10),[Месяц]),N'Все месяцы') AS [Месяц],
 SUM([Экземпляры]) AS [Штук], SUM([Выручка]) AS [Рублей]
FROM dbo.vBookSales
GROUP BY GROUPING SETS (([Автор]),([Месяц]))
ORDER BY 1,2;
