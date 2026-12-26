:ON ERROR EXIT
-- Самостоятельная работа по T-SQL. Смольников Герман, 9/3-РПО-24/2
/*
1. WHERE и HAVING
WHERE отбирает строки до группировки. HAVING проверяет целые группы, например отделы
со средней зарплатой выше заданного порога.

2. UNION и UNION ALL
UNION удаляет повторяющиеся строки из объединённого результата. UNION ALL сохраняет
каждую строку и не требует отдельной операции устранения дубликатов.

3. APPLY
Правая часть APPLY может использовать поля текущей строки слева. CROSS APPLY исключает
строку без результата справа. OUTER APPLY оставляет её и подставляет NULL.

4. Представление и процедура
Представление можно включать в FROM, например для соединения статистики продаж с отделами.
Процедуру вызывают командой EXEC. Она может принимать параметры, проверять их и выдавать
несколько результатов, например список сотрудников и итоговую строку отчёта.

5. Окно и GROUP BY
Оконная функция вычисляет показатель для каждой строки по связанному набору строк.
GROUP BY сворачивает строки в группы. Окно позволяет показать и зарплату сотрудника,
и среднюю зарплату его отдела в одной строке.
*/
USE master;
GO
IF DB_ID('GS_Employees') IS NOT NULL THROW 51000,N'База GS_Employees уже существует',1;
GO
CREATE DATABASE GS_Employees;
GO
USE GS_Employees;
GO

CREATE TABLE dbo.Employees (
    EmployeeID   INT PRIMARY KEY,
    Name         NVARCHAR(100)  NOT NULL,
    ManagerID    INT NULL REFERENCES dbo.Employees(EmployeeID),
    DepartmentID INT NOT NULL,
    Salary       DECIMAL(10,2)  NOT NULL,
    HireDate     DATE           NOT NULL
);
CREATE TABLE dbo.Departments (
    DepartmentID INT PRIMARY KEY,
    Name         NVARCHAR(100) NOT NULL,
    City         NVARCHAR(50)
);
CREATE TABLE dbo.Sales (
    SaleID     INT PRIMARY KEY,
    EmployeeID INT NOT NULL REFERENCES dbo.Employees(EmployeeID),
    SaleDate   DATE NOT NULL,
    Amount     DECIMAL(10,2) NOT NULL
);
INSERT INTO dbo.Departments VALUES
(1, 'IT', N'Москва'),
(2, 'Sales', N'Санкт-Петербург'),
(3, 'HR', N'Москва');
INSERT INTO dbo.Employees VALUES
(1, N'Иванов',  NULL, 1, 200000, '2015-03-01'),
(2, N'Петров',  1,    1, 150000, '2018-06-15'),
(3, N'Сидоров', 1,    2, 120000, '2019-09-01'),
(4, N'Кузнецов',2,    1, 100000, '2021-01-10'),
(5, N'Смирнова',3,    2,  90000, '2022-05-20'),
(6, N'Попов',   3,    3,  80000, '2023-02-01');
INSERT INTO dbo.Sales VALUES
(1, 2, '2023-01-15', 5000),
(2, 2, '2023-02-20', 7000),
(3, 2, '2023-03-25', 3000),
(4, 3, '2023-01-10', 8000),
(5, 3, '2023-04-05', 6000),
(6, 4, '2023-05-01', 2000),
(7, 5, '2023-06-01', 9000);
GO
-- 1. Средняя считается до отбора по дате. На данных задания выборка пуста.
WITH Company AS (SELECT AVG(Salary) AS AvgSalary FROM dbo.Employees)
SELECT e.Name,e.Salary,e.HireDate,e.Salary-c.AvgSalary AS Deviation
FROM dbo.Employees e CROSS JOIN Company c
WHERE e.Salary>c.AvgSalary AND e.HireDate>'20200101' ORDER BY e.Salary DESC;
SELECT AVG(Salary) AS AvgSalary,MAX(CASE WHEN HireDate>'20200101' THEN Salary END) AS MaxAfter2020
FROM dbo.Employees;

-- 2. Иерархия от руководителя к подчинённым
WITH Tree AS (
 SELECT EmployeeID,Name,ManagerID,0 AS [Level],CAST(Name AS nvarchar(max)) AS [Path]
 FROM dbo.Employees WHERE ManagerID IS NULL
 UNION ALL
 SELECT e.EmployeeID,e.Name,e.ManagerID,t.[Level]+1,CAST(t.[Path]+N' → '+e.Name AS nvarchar(max))
 FROM dbo.Employees e JOIN Tree t ON e.ManagerID=t.EmployeeID
)
SELECT EmployeeID,Name,ManagerID,[Level],[Path] FROM Tree ORDER BY [Level],EmployeeID;

-- 3. Сравнение зарплат и накопительный итог по дате приёма
SELECT Name,DepartmentID,Salary,
 RANK() OVER(PARTITION BY DepartmentID ORDER BY Salary DESC) AS RankInDept,
 AVG(Salary) OVER(PARTITION BY DepartmentID) AS AvgSalaryDept,
 SUM(Salary) OVER(PARTITION BY DepartmentID ORDER BY HireDate,EmployeeID ROWS UNBOUNDED PRECEDING) AS RunningTotal,
 Salary-MAX(Salary) OVER(PARTITION BY DepartmentID) AS DiffToMax
FROM dbo.Employees ORDER BY DepartmentID,RankInDept,EmployeeID;

-- 4. При совпадении дат более поздней считаем запись с большим SaleID.
SELECT e.Name,x.SaleDate,x.Amount,x.RowNum
FROM dbo.Employees e OUTER APPLY (
 SELECT TOP (2) s.SaleDate,s.Amount,ROW_NUMBER() OVER(ORDER BY s.SaleDate DESC,s.SaleID DESC) AS RowNum
 FROM dbo.Sales s WHERE s.EmployeeID=e.EmployeeID ORDER BY s.SaleDate DESC,s.SaleID DESC
) x ORDER BY e.EmployeeID,x.RowNum;
GO
-- 5. Статистика по компании
CREATE VIEW dbo.vw_EmployeeStats AS
WITH Totals AS (
 SELECT e.EmployeeID,e.Name,d.Name AS DepartmentName,COALESCE(SUM(s.Amount),0) AS TotalSales,
 COUNT(s.SaleID) AS SalesCount
 FROM dbo.Employees e JOIN dbo.Departments d ON d.DepartmentID=e.DepartmentID
 LEFT JOIN dbo.Sales s ON s.EmployeeID=e.EmployeeID
 GROUP BY e.EmployeeID,e.Name,d.Name
)
SELECT *,RANK() OVER(ORDER BY TotalSales DESC) AS RankInCompany FROM Totals;
GO
SELECT * FROM dbo.vw_EmployeeStats ORDER BY RankInCompany,EmployeeID;
GO
-- 6. Итоги по сотрудникам, прошедшим фильтр. При пустом списке вернутся нули.
CREATE PROCEDURE dbo.usp_GetDepartmentReport @DepartmentID int,@MinSalary decimal(10,2)=0 AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.Departments WHERE DepartmentID=@DepartmentID)
   THROW 51001,N'Отдел не найден',1;
 SELECT EmployeeID,Name,Salary,HireDate INTO #Report FROM dbo.Employees
 WHERE DepartmentID=@DepartmentID AND Salary>=@MinSalary;
 SELECT * FROM #Report ORDER BY Salary DESC,EmployeeID;
 SELECT COUNT(*) AS TotalEmployees,COALESCE(SUM(Salary),0) AS TotalSalary FROM #Report;
END;
GO
EXEC dbo.usp_GetDepartmentReport 1,150000;
EXEC dbo.usp_GetDepartmentReport 3;
BEGIN TRY
 EXEC dbo.usp_GetDepartmentReport 99;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>51001 THROW;
 SELECT ERROR_MESSAGE() AS [Проверка отсутствующего отдела];
END CATCH;
GO
-- 7. Поднимаемся от сотрудника к корню.
CREATE FUNCTION dbo.fn_GetEmployeeLevel(@EmployeeID int) RETURNS int AS
BEGIN
 DECLARE @depth int;
 WITH Parents AS (
  SELECT ManagerID,0 AS depth FROM dbo.Employees WHERE EmployeeID=@EmployeeID
  UNION ALL
  SELECT e.ManagerID,p.depth+1 FROM dbo.Employees e JOIN Parents p ON e.EmployeeID=p.ManagerID
 )
 SELECT @depth=depth FROM Parents WHERE ManagerID IS NULL;
 RETURN @depth;
END;
GO
SELECT EmployeeID,Name,dbo.fn_GetEmployeeLevel(EmployeeID) AS [Level]
FROM dbo.Employees ORDER BY EmployeeID;
