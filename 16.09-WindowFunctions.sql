-- Смольников Герман Сергеевич, 9/3-РПО-24/2
-- 16.09. Оконные функции и сортировка в SQL Server
-- Выбрать GS_College (или учебную College с таблицей dbo.TEACHER) и выполнить файл целиком.
-- Если dbo.TEACHER отсутствует, используются данные из примера занятия.

SET NOCOUNT ON;

DECLARE @Teacher TABLE
(
    TEACHER      nvarchar(50) PRIMARY KEY,
    TEACHER_NAME nvarchar(200),
    PULPIT       nvarchar(50),
    GENDER       nvarchar(10)
);

IF OBJECT_ID(N'dbo.TEACHER', N'U') IS NOT NULL
BEGIN
    INSERT INTO @Teacher (TEACHER, TEACHER_NAME, PULPIT, GENDER)
    EXEC sys.sp_executesql N'SELECT TEACHER, TEACHER_NAME, PULPIT, GENDER FROM dbo.TEACHER;';
    PRINT N'Источник данных: dbo.TEACHER';
END
ELSE
BEGIN
    PRINT N'Источник данных: учебный пример из 11 строк';
    INSERT INTO @Teacher (TEACHER, TEACHER_NAME, PULPIT, GENDER)
    VALUES
        (N'T01', N'Иванов Иван Иванович',       N'K_IVT', N'М'),
        (N'T02', N'Петров Пётр Петрович',       N'K_IVT', N'М'),
        (N'T03', N'Сидорова Анна Сергеевна',    N'K_PI',  N'Ж'),
        (N'T04', N'Кузнецова Мария Ивановна',   N'K_PI',  N'Ж'),
        (N'T05', N'Волкова Ольга Дмитриевна',   N'K_MAT', N'Ж'),
        (N'T06', N'Смирнов Алексей Владимирович',N'K_MAT', N'М'),
        (N'T07', N'Фёдоров Сергей Николаевич',  N'K_MGT', N'М'),
        (N'T08', N'Соколов Артём Игоревич',     N'K_LAW', N'М'),
        (N'T09', N'Новикова Елена Павловна',    N'K_ECO', N'Ж'),
        (N'T10', N'Морозов Дмитрий Андреевич',  N'K_PHY', N'М'),
        (N'T11', N'English John',               N'K_LIN', N'М');
END;

-- Слайд 4. При совпадении ФИО порядок задаёт код преподавателя.
SELECT NULL AS [rank],
       TEACHER_NAME AS [name],
       PULPIT AS department
FROM @Teacher
ORDER BY TEACHER_NAME DESC, TEACHER;

-- Слайд 6. Одинаковые ФИО получают один ранг без пропуска следующего номера.
SELECT DENSE_RANK() OVER (ORDER BY TEACHER_NAME DESC) AS [rank],
       TEACHER_NAME AS [name],
       PULPIT AS department
FROM @Teacher
ORDER BY [rank], TEACHER;

-- Слайд 8. То же окно в многострочной записи.
SELECT DENSE_RANK() OVER (
           ORDER BY TEACHER_NAME DESC
       ) AS [rank],
       TEACHER_NAME AS [name],
       PULPIT AS department
FROM @Teacher
ORDER BY [rank], TEACHER;

-- Слайд 9. У каждого окна своё направление сортировки.
-- Для 11 разных ФИО сумма двух рангов в каждой строке равна 12.
SELECT DENSE_RANK() OVER (ORDER BY TEACHER_NAME ASC) AS r_asc,
       DENSE_RANK() OVER (ORDER BY TEACHER_NAME DESC) AS r_desc,
       TEACHER_NAME AS [name],
       PULPIT AS department
FROM @Teacher
ORDER BY TEACHER_NAME, TEACHER;

-- Слайд 12. Внутри каждой кафедры ФИО упорядочены по убыванию.
-- Псевдоним salary взят из задания. В этом столбце выводится пол преподавателя.
SELECT NULL AS [rank],
       TEACHER_NAME AS [name],
       PULPIT AS department,
       GENDER AS salary
FROM @Teacher
ORDER BY PULPIT ASC, TEACHER_NAME DESC, TEACHER;
