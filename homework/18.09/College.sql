:ON ERROR EXIT
USE master;
GO
IF DB_ID(N'GS_College') IS NOT NULL THROW 51000,N'GS_College уже существует. Используйте чистый экземпляр.',1;
GO
CREATE DATABASE GS_College;
GO
ALTER DATABASE GS_College SET ALLOW_SNAPSHOT_ISOLATION ON;
GO
USE GS_College;
GO
CREATE TABLE dbo.STUDENT(
 IDStudent int PRIMARY KEY, FullName nvarchar(90) NOT NULL,
 AdmissionYear smallint NOT NULL, GraduationYear smallint NULL,
 CHECK(GraduationYear>=AdmissionYear)
);
INSERT dbo.STUDENT VALUES
 (1,N'Егор Лебедев',2021,2025),(2,N'Анна Котова',2022,2026),
 (3,N'Иван Жуков',2022,2026),(4,N'Ольга Морозова',2025,NULL),
 (5,N'Сергей Волков',2026,NULL),(6,N'Алёна Орлова',2026,NULL),(7,N'Антон Лисин',2026,NULL);
GO
CREATE FUNCTION dbo.fn_BuiltInFunctionsDemo(@text nvarchar(100), @num decimal(12,2))
RETURNS TABLE AS RETURN
(
 SELECT LEN(@text) AS [Длина], UPPER(@text) AS [Верхний], LOWER(@text) AS [Нижний],
 REVERSE(@text) AS [Реверс], LEFT(@text,5) AS [Слева], RIGHT(@text,5) AS [Справа],
 SUBSTRING(@text,2,3) AS [Фрагмент], ROUND(@num,1) AS [Округление],
 ABS(@num) AS [Модуль], CEILING(@num) AS [Вверх], FLOOR(@num) AS [Вниз],
 SQRT(ABS(@num)) AS [Корень], CONVERT(varchar(19),GETDATE(),120) AS [Сейчас],
 YEAR(GETDATE()) AS [Год], MONTH(GETDATE()) AS [Месяц], DAY(GETDATE()) AS [День],
 COALESCE(NULLIF(@text,N''),N'пусто') AS [Проверка], CAST(@num AS int) AS [Целая часть]
);
GO
CREATE PROCEDURE dbo.usp_StudentsInOutDiff @year int=NULL AS
BEGIN
 SET NOCOUNT ON;
 -- Считаем фактические выпуски, включая годы без набора.
 WITH Events AS (
   SELECT AdmissionYear AS Y, 1 AS Enrolled, 0 AS Graduated FROM dbo.STUDENT
   UNION ALL
   SELECT GraduationYear,0,1 FROM dbo.STUDENT WHERE GraduationYear IS NOT NULL
 )
 SELECT Y AS [Год], SUM(Enrolled) AS [Поступило], SUM(Graduated) AS [Выпустилось],
        SUM(Enrolled-Graduated) AS [Разница]
 FROM Events WHERE @year IS NULL OR Y=@year GROUP BY Y ORDER BY Y;
END;
GO
-- Выделить эти запросы для снимка кода и результата.
SELECT [Длина],[Верхний],[Реверс],[Модуль],[Вниз],[Год]
FROM dbo.fn_BuiltInFunctionsDemo(N'SQL Server',-16.75);
EXEC dbo.usp_StudentsInOutDiff @year=2026;
GO
SELECT * FROM dbo.fn_BuiltInFunctionsDemo(N'SQL Server',-16.75);
EXEC dbo.usp_StudentsInOutDiff;
