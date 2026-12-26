:ON ERROR EXIT
USE GS_Class;
GO
-- 1. Средняя оценка. Дробная часть сохраняется.
CREATE OR ALTER FUNCTION dbo.GetStudentAvgGrade(@student_id int)
RETURNS decimal(10,6) AS
BEGIN
 DECLARE @avg decimal(10,6);
 SELECT @avg=AVG(CONVERT(decimal(10,6),Note)) FROM dbo.Progress WHERE IDStudent=@student_id;
 RETURN ISNULL(@avg,0);
END;
GO
-- 3. Добавление
CREATE OR ALTER PROCEDURE dbo.AddStudent @first nvarchar(50), @last nvarchar(50),
 @email nvarchar(120), @group_id int, @year smallint AS
BEGIN
 IF NOT EXISTS(SELECT 1 FROM dbo.StudyGroups WHERE IDGroup=@group_id)
    THROW 51001,N'Группа не найдена',1;
 INSERT dbo.Student([Name],Email,IDGroup,AdmissionYear)
 VALUES(CONCAT(@last,N' ',@first),@email,@group_id,@year);
END;
GO
-- 4. Перевод
CREATE OR ALTER PROCEDURE dbo.TransferStudent @student_id int,@new_group_id int AS
BEGIN
 IF NOT EXISTS(SELECT 1 FROM dbo.StudyGroups WHERE IDGroup=@new_group_id)
    THROW 51001,N'Группа не найдена',1;
 UPDATE dbo.Student SET IDGroup=@new_group_id WHERE IDStudent=@student_id;
 IF @@ROWCOUNT=0 THROW 51002,N'Студент не найден',1;
END;
GO
-- 6. Размер стипендии
CREATE OR ALTER FUNCTION dbo.GetScholarship(@student_id int) RETURNS int AS
BEGIN
 DECLARE @avg decimal(10,6)=dbo.GetStudentAvgGrade(@student_id);
 RETURN CASE WHEN @avg>=4.5 THEN 3000 WHEN @avg>=4 THEN 2000 ELSE 0 END;
END;
GO
-- 8. Удаление связанных записей
CREATE OR ALTER PROCEDURE dbo.DeleteStudent @student_id int AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  DELETE dbo.Progress WHERE IDStudent=@student_id;
  DELETE dbo.Scholarships WHERE student_id=@student_id;
  DELETE dbo.Student WHERE IDStudent=@student_id;
  IF @@ROWCOUNT=0 THROW 51002,N'Студент не найден',1;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
-- 14. Выходные параметры
CREATE OR ALTER PROCEDURE dbo.GetStudentInfo @student_id int,
 @avg_grade decimal(10,6) OUTPUT,@total_grades int OUTPUT AS
BEGIN
 SELECT @avg_grade=COALESCE(AVG(CONVERT(decimal(10,6),Note)),0),@total_grades=COUNT(*)
 FROM dbo.Progress WHERE IDStudent=@student_id;
END;
GO
-- 15. Повторный запуск в тот же день пересчитывает сумму.
CREATE OR ALTER PROCEDURE dbo.AssignScholarships AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 DECLARE @id int,@today date=GETDATE(),@amount int;
 DECLARE students CURSOR LOCAL FAST_FORWARD FOR SELECT IDStudent FROM dbo.Student ORDER BY IDStudent;
 BEGIN TRAN;
 OPEN students;
 FETCH NEXT FROM students INTO @id;
 WHILE @@FETCH_STATUS=0
 BEGIN
   SET @amount=dbo.GetScholarship(@id);
   UPDATE dbo.Scholarships WITH(UPDLOCK,HOLDLOCK) SET amount=@amount
   WHERE student_id=@id AND assigned_date=@today;
   IF @@ROWCOUNT=0 INSERT dbo.Scholarships VALUES(@id,@amount,@today);
   FETCH NEXT FROM students INTO @id;
 END;
 CLOSE students;
 DEALLOCATE students;
 COMMIT;
END;
GO
EXEC dbo.AddStudent N'Лев',N'Белов',N'lev@example.org',1,2026;
DECLARE @id int=(SELECT IDStudent FROM dbo.Student WHERE Email='lev@example.org');
EXEC dbo.TransferStudent @id,2;
INSERT dbo.Progress VALUES(@id,N'БД',5,'20260918');
SELECT * FROM dbo.Student WHERE IDStudent=@id;
EXEC dbo.DeleteStudent @id;
IF EXISTS(SELECT 1 FROM dbo.Progress WHERE IDStudent=@id) THROW 51003,N'Оценки остались',1;
DECLARE @avg decimal(10,6), @n int;
EXEC dbo.GetStudentInfo 1,@avg OUTPUT,@n OUTPUT;
SELECT @avg AS AvgGrade,@n AS TotalGrades;
EXEC dbo.AssignScholarships;
SELECT s.[Name],dbo.GetStudentAvgGrade(s.IDStudent) AS AvgGrade,h.amount,h.assigned_date
FROM dbo.Student s JOIN dbo.Scholarships h ON h.student_id=s.IDStudent ORDER BY s.IDStudent;
GO
-- Три лучшие оценки и последняя оценка с сохранением студентов без оценок
SELECT s.[Name],p.* FROM dbo.Student s CROSS APPLY (
 SELECT TOP (3) SubjectName,Note,PDate FROM dbo.Progress WHERE IDStudent=s.IDStudent
 ORDER BY Note DESC,PDate DESC,GradeID DESC
) p ORDER BY s.IDStudent,p.Note DESC,p.PDate DESC;
SELECT s.[Name],p.* FROM dbo.Student s OUTER APPLY (
 SELECT TOP (1) SubjectName,Note,PDate FROM dbo.Progress WHERE IDStudent=s.IDStudent
 ORDER BY PDate DESC,GradeID DESC
) p ORDER BY s.IDStudent;

-- Пять классических запросов
SELECT s.IDStudent,s.[Name],AVG(1.0*p.Note) AS AvgGrade FROM dbo.Student s
INNER JOIN dbo.Progress p ON s.IDStudent=p.IDStudent GROUP BY s.IDStudent,s.[Name];
SELECT s.[Name],(SELECT MAX(Note) FROM dbo.Progress p WHERE p.IDStudent=s.IDStudent) AS BestGrade FROM dbo.Student s;
SELECT s.[Name] FROM dbo.Student s WHERE EXISTS(SELECT 1 FROM dbo.Progress p WHERE p.IDStudent=s.IDStudent AND Note=5);
WITH Grades AS (SELECT IDStudent,COUNT(*) AS GradeCount FROM dbo.Progress GROUP BY IDStudent)
SELECT s.[Name],g.GradeCount FROM dbo.Student s JOIN Grades g ON g.IDStudent=s.IDStudent;
SELECT IDStudent,AVG(1.0*Note) AS AvgGrade FROM dbo.Progress GROUP BY IDStudent HAVING AVG(1.0*Note)>4;

-- 1. Агрегаты по студенту
SELECT IDStudent,Note,SUM(Note) OVER(PARTITION BY IDStudent) AS Total,
 AVG(1.0*Note) OVER(PARTITION BY IDStudent) AS MeanGrade,
 COUNT(*) OVER(PARTITION BY IDStudent) AS Cnt,MIN(Note) OVER(PARTITION BY IDStudent) AS Minimum,
 MAX(Note) OVER(PARTITION BY IDStudent) AS Maximum FROM dbo.Progress ORDER BY IDStudent,GradeID;
-- 2. Место по баллу и соседние оценки по времени
SELECT IDStudent,Note,PDate,
 ROW_NUMBER() OVER(PARTITION BY IDStudent ORDER BY Note DESC,GradeID) AS rn,
 RANK() OVER(PARTITION BY IDStudent ORDER BY Note DESC) AS rnk,
 DENSE_RANK() OVER(PARTITION BY IDStudent ORDER BY Note DESC) AS dense_rnk,
 NTILE(4) OVER(PARTITION BY IDStudent ORDER BY Note DESC,GradeID) AS quartile,
 LAG(Note,1,0) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID) AS PrevNote,
 LEAD(Note,1,0) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID) AS NextNote
FROM dbo.Progress ORDER BY IDStudent,PDate,GradeID;
-- 3. Накопительная сумма, первая и последняя оценка, средняя за три работы
SELECT IDStudent,Note,PDate,
 SUM(Note) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID ROWS UNBOUNDED PRECEDING) AS RunningTotal,
 FIRST_VALUE(Note) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS FirstNote,
 LAST_VALUE(Note) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS LastNote,
 AVG(1.0*Note) OVER(PARTITION BY IDStudent ORDER BY PDate,GradeID ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS MovingAvg3
FROM dbo.Progress ORDER BY IDStudent,PDate,GradeID;
