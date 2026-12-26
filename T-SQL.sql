-- Смольников Герман, 9/3-РПО-24/2. Запуск целиком в новом окне SSMS.
-- Все объекты учебной схемы создаются внутри транзакции.
USE tempdb;
GO
SET NOCOUNT ON;
IF @@TRANCOUNT <> 0 OR (@@OPTIONS & 2) <> 0
BEGIN
    PRINT N'Откройте новое окно с отключёнными неявными транзакциями.';
    RETURN;
END;
IF SCHEMA_ID(N'Lab28GS') IS NOT NULL
BEGIN
    PRINT N'Схема Lab28GS уже занята. Выполнение отменено.';
    RETURN;
END;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC(N'CREATE SCHEMA Lab28GS');
    CREATE TABLE Lab28GS.AUDITORIUM (
        ROOM int PRIMARY KEY, AUDITORIUM_TYPE nvarchar(10),
        AUDITORIUM_CAPACITY int NOT NULL CHECK (AUDITORIUM_CAPACITY > 0)
    );
    INSERT Lab28GS.AUDITORIUM VALUES
        (101,N'ЛК',500),(102,N'ЛК',300),(201,N'ЛБ-К',400),(202,N'ПР',200);

    CREATE TABLE Lab28GS.FACULTY (FACULTY nvarchar(10) PRIMARY KEY);
    INSERT Lab28GS.FACULTY VALUES (N'ИДиП'),(N'ИТ');
    CREATE TABLE Lab28GS.PULPIT (
        PULPIT nvarchar(10) PRIMARY KEY, PULPIT_NAME nvarchar(80),
        FACULTY nvarchar(10) REFERENCES Lab28GS.FACULTY
    );
    INSERT Lab28GS.PULPIT VALUES
        (N'ПО',N'Программное обеспечение',N'ИТ'),(N'ИЗД',N'Издательское дело',N'ИДиП');
    CREATE TABLE Lab28GS.TEACHER (
        TEACHER int PRIMARY KEY, TEACHER_NAME nvarchar(80), GENDER nchar(1),
        PULPIT nvarchar(10) REFERENCES Lab28GS.PULPIT
    );
    INSERT Lab28GS.TEACHER VALUES
        (1,N'Орлов Владимир Петрович',N'м',N'ПО'),
        (2,N'Лукина Анна Игоревна',N'ж',N'ПО'),
        (3,N'Белов Владимир Олегович',N'м',N'ИЗД');
    CREATE TABLE Lab28GS.[GROUPS] (IDGROUP int PRIMARY KEY, FACULTY nvarchar(10) REFERENCES Lab28GS.FACULTY);
    INSERT Lab28GS.[GROUPS] VALUES (1,N'ИДиП'),(2,N'ИТ'),(3,N'ИДиП');
    CREATE TABLE Lab28GS.STUDENT (IDSTUDENT int PRIMARY KEY, IDGROUP int REFERENCES Lab28GS.[GROUPS]);
    INSERT Lab28GS.STUDENT VALUES (1,1),(2,1),(3,2),(4,3);
    CREATE TABLE Lab28GS.SUBJECT (TITLE nvarchar(50), PULPIT nvarchar(10) REFERENCES Lab28GS.PULPIT);
    INSERT Lab28GS.SUBJECT VALUES (N'Базы данных',N'ПО'),(N'Алгоритмы',N'ПО'),(N'Верстка',N'ИЗД');

    -- 28. Вложенные блоки. Переменная доступна вплоть до конца пакета.
    BEGIN
        DECLARE @students int = (SELECT COUNT(*) FROM Lab28GS.STUDENT);
        BEGIN
            DECLARE @rooms int = (SELECT COUNT(*) FROM Lab28GS.AUDITORIUM);
            PRINT CONCAT(N'Студентов ', @students);
        END;
        PRINT CONCAT(N'Аудиторий ', @rooms);
    END;
    -- RETURN завершает только вложенный динамический пакет, а не внешний скрипт.
    EXEC(N'PRINT N''Начало пакета''; RETURN; PRINT N''Эта строка не выполняется'';');
    PRINT N'Внешний пакет продолжается';
    DECLARE @teachers int = (SELECT COUNT(*) FROM Lab28GS.TEACHER);
    PRINT CONCAT(N'Преподавателей ', @teachers);
    SELECT AUDITORIUM_TYPE, COUNT(*) AS [Аудиторий] FROM Lab28GS.AUDITORIUM GROUP BY AUDITORIUM_TYPE;
    SELECT p.PULPIT, COUNT(s.TITLE) AS [Предметов] FROM Lab28GS.PULPIT p
    LEFT JOIN Lab28GS.SUBJECT s ON p.PULPIT=s.PULPIT GROUP BY p.PULPIT;

    -- 29-31. Ветвление и доля аудиторий с вместимостью выше средней.
    IF EXISTS (SELECT 1 FROM Lab28GS.PULPIT) PRINT N'Есть кафедры';
    ELSE PRINT N'Кафедр нет';
    DECLARE @total int = (SELECT SUM(AUDITORIUM_CAPACITY) FROM Lab28GS.AUDITORIUM);
    IF @total > 200
    BEGIN
        PRINT N'Больше 200 мест';
        SELECT CAST(100.0 * COUNT(*) / NULLIF(@rooms,0) AS decimal(5,2)) AS [Выше среднего, %]
        FROM Lab28GS.AUDITORIUM
        WHERE AUDITORIUM_CAPACITY > (SELECT AVG(1.0*AUDITORIUM_CAPACITY) FROM Lab28GS.AUDITORIUM);
    END
    ELSE IF @total >= 100 PRINT N'100-200 мест';
    ELSE IF @total >= 50 PRINT N'50-99 мест';
    ELSE PRINT N'Меньше 50 мест';

    -- 32-33. Поисковый и простой CASE.
    SELECT @total AS [Мест], CASE WHEN @total>200 THEN N'Больше 200'
        WHEN @total>=100 THEN N'100-200' WHEN @total>=50 THEN N'50-99' ELSE N'Меньше 50' END AS [Диапазон];
    SELECT CASE COUNT(*) WHEN 0 THEN N'нет' WHEN 1 THEN N'один' WHEN 2 THEN N'два'
        WHEN 3 THEN N'три' ELSE N'больше трёх' END AS [Владимиров]
    FROM Lab28GS.TEACHER WHERE TEACHER_NAME LIKE N'% Владимир %';

    -- 34. Округление вверх гарантирует рост даже для маленьких аудиторий.
    SAVE TRANSACTION RoomStart;
    WHILE @total < 2000
    BEGIN
        UPDATE Lab28GS.AUDITORIUM SET AUDITORIUM_CAPACITY=CEILING(AUDITORIUM_CAPACITY*1.05);
        SELECT @total=SUM(AUDITORIUM_CAPACITY) FROM Lab28GS.AUDITORIUM;
        PRINT CONCAT(N'Всего мест ',@total);
    END;
    ROLLBACK TRANSACTION RoomStart;

    -- 35. Одна команда в цикле и блок из двух команд.
    DECLARE @i int=0;
    WHILE @i<5 SET @i+=1;
    PRINT @i;
    SET @i=0;
    WHILE @i<5
    BEGIN
        SET @i+=1;
        PRINT @i;
    END;

    -- 36. Разные темпы увеличения по типам.
    DECLARE @places int;
    SELECT @places=SUM(AUDITORIUM_CAPACITY) FROM Lab28GS.AUDITORIUM WHERE AUDITORIUM_TYPE IN (N'ЛК',N'ЛБ-К');
    WHILE @places<1500
    BEGIN
        UPDATE Lab28GS.AUDITORIUM SET AUDITORIUM_CAPACITY=CEILING(AUDITORIUM_CAPACITY*
            CASE AUDITORIUM_TYPE WHEN N'ЛК' THEN 1.10 ELSE 1.05 END)
        WHERE AUDITORIUM_TYPE IN (N'ЛК',N'ЛБ-К');
        SELECT @places=SUM(AUDITORIUM_CAPACITY) FROM Lab28GS.AUDITORIUM WHERE AUDITORIUM_TYPE IN (N'ЛК',N'ЛБ-К');
        PRINT CONCAT(N'ЛК и ЛБ-К ',@places);
    END;

    -- 37. A0 B0 A1 B1 A2 A3
    SET @i=0;
    DECLARE @x int;
    WHILE @i<5
    BEGIN
        SET @x=@i;
        SET @i+=1;
        PRINT CONCAT('A',@x);
        IF @x=2 CONTINUE;
        IF @x=3 BREAK;
        PRINT CONCAT('B',@x);
    END;

    -- 38-40. Три ожидаемые ошибки. После каждой выполнение продолжается.
    SET XACT_ABORT OFF;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    DECLARE @zero int=0;
    BEGIN TRY
        SELECT 3/@zero AS [Частное];
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>8134 THROW;
        SELECT ERROR_NUMBER() AS [Код], ERROR_MESSAGE() AS [Деление на ноль];
    END CATCH;
    BEGIN TRY
        UPDATE Lab28GS.TEACHER SET TEACHER=1 WHERE TEACHER=2;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>2627 THROW;
        SELECT ERROR_NUMBER() AS [Код], ERROR_MESSAGE() AS [Сообщение],
            ERROR_SEVERITY() AS [Уровень], ERROR_STATE() AS [Состояние],
            ERROR_PROCEDURE() AS [Процедура], ERROR_LINE() AS [Строка];
    END CATCH;
    BEGIN TRY
        IF @zero=0 RAISERROR(N'Делитель равен нулю',10,1);
        IF EXISTS(SELECT 1 FROM Lab28GS.PULPIT WHERE PULPIT=N'ПО')
            RAISERROR(N'Кафедра ПО уже существует',11,2);
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>50000 THROW;
        SELECT ERROR_MESSAGE() AS [Сообщение], ERROR_SEVERITY() AS [Уровень], ERROR_STATE() AS [Состояние];
    END CATCH;

    -- 41-42. Короткое ожидание до заданного времени и пять пауз.
    DECLARE @target char(8)=CONVERT(char(8),DATEADD(second,3,SYSDATETIME()),108);
    SELECT SYSDATETIME() AS [Начало], @target AS [До];
    WAITFOR TIME @target;
    SET @i=0;
    WHILE @i<5
    BEGIN
        WAITFOR DELAY '00:00:01';
        SET @i+=1;
        SELECT @i AS [Шаг], SYSDATETIME() AS [Время];
    END;

    -- 43-46. Чтение преподавателей кафедры по одной строке.
    DECLARE @id int,@name nvarchar(80),@gender nchar(1);
    DECLARE c_teacher CURSOR LOCAL FAST_FORWARD FOR
        SELECT TEACHER,TEACHER_NAME,GENDER FROM Lab28GS.TEACHER WHERE PULPIT=N'ПО' ORDER BY TEACHER;
    OPEN c_teacher;
    FETCH NEXT FROM c_teacher INTO @id,@name,@gender;
    WHILE @@FETCH_STATUS=0
    BEGIN
        PRINT CONCAT(@id,N' ',@name,N' ',@gender);
        FETCH NEXT FROM c_teacher INTO @id,@name,@gender;
    END;
    CLOSE c_teacher;
    DEALLOCATE c_teacher;

    -- 47-50. Каждое CREATE выполняется в отдельном пакете.
    EXEC(N'CREATE PROCEDURE Lab28GS.GET_PULPITS AS
        SELECT PULPIT,PULPIT_NAME,FACULTY FROM Lab28GS.PULPIT ORDER BY PULPIT;');
    EXEC Lab28GS.GET_PULPITS;
    EXEC(N'CREATE FUNCTION Lab28GS.COUNT_STUDENTS(@faculty nvarchar(10))
        RETURNS int AS
        BEGIN
            DECLARE @n int;
            SELECT @n=COUNT(*) FROM Lab28GS.FACULTY f
            JOIN Lab28GS.[GROUPS] g ON g.FACULTY=f.FACULTY
            JOIN Lab28GS.STUDENT s ON s.IDGROUP=g.IDGROUP
            WHERE f.FACULTY=@faculty;
            RETURN @n;
        END');
    EXEC(N'SELECT FACULTY, Lab28GS.COUNT_STUDENTS(FACULTY) AS [Студентов] FROM Lab28GS.FACULTY;
          IF Lab28GS.COUNT_STUDENTS(N''ИДиП'')<>3 THROW 51001,N''Ошибка подсчёта'',1;');

    -- 51. Триггер регистрирует изменение цены каждой строки.
    CREATE TABLE Lab28GS.Products(ProductID int NOT NULL, Price decimal(10,2));
    CREATE UNIQUE CLUSTERED INDEX IX_ProductID ON Lab28GS.Products(ProductID);
    CREATE TABLE Lab28GS.PriceLog(ProductID int, OldPrice decimal(10,2), NewPrice decimal(10,2));
    INSERT Lab28GS.Products VALUES (1,100),(2,250);
    EXEC(N'CREATE TRIGGER Lab28GS.AUD_AFTER_UPDA ON Lab28GS.Products AFTER UPDATE AS
    BEGIN
        SET NOCOUNT ON;
        INSERT Lab28GS.PriceLog(ProductID,OldPrice,NewPrice)
        SELECT i.ProductID,d.Price,i.Price FROM inserted i
        JOIN deleted d ON d.ProductID=i.ProductID WHERE d.Price<>i.Price;
    END');
    UPDATE Lab28GS.Products SET Price=Price*1.10;
    SELECT * FROM Lab28GS.PriceLog ORDER BY ProductID;
    IF (SELECT COUNT(*) FROM Lab28GS.PriceLog)<>2 THROW 51002,N'Ошибка триггера',1;
    EXEC sys.sp_help N'Lab28GS.TEACHER';
    ROLLBACK TRANSACTION;
    PRINT N'Практика завершена. Учебные объекты удалены.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
