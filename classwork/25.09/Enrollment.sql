:ON ERROR EXIT
USE GS_Class;
GO
CREATE TABLE dbo.Courses(CourseID int PRIMARY KEY,Title nvarchar(50),FreeSeats int NOT NULL CHECK(FreeSeats>=0));
INSERT dbo.Courses VALUES(1,N'Базы данных',3),(2,N'Сети',1),(3,N'Тестирование',1);
CREATE TABLE dbo.Enrollments(
 CourseID int REFERENCES dbo.Courses, IDStudent int REFERENCES dbo.Student, Semester int,
 PRIMARY KEY(CourseID,IDStudent,Semester)
);
CREATE TABLE dbo.AuditLog(
 ID int IDENTITY PRIMARY KEY, IDStudent int NOT NULL, OldGroup int, NewGroup int,
 ChangedAt datetime2 DEFAULT SYSDATETIME(), CHECK(OldGroup<>NewGroup)
);
GO
-- 1.1 и 2.2. Изменяем число мест и запись одной транзакцией.
CREATE OR ALTER PROCEDURE dbo.Enroll @course int,@student int,@semester int AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  UPDATE dbo.Courses SET FreeSeats=FreeSeats-1 WHERE CourseID=@course AND FreeSeats>0;
  IF @@ROWCOUNT=0 THROW 51010,N'Нет мест или курс не найден',1;
  INSERT dbo.Enrollments VALUES(@course,@student,@semester);
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
EXEC dbo.Enroll 1,1,1;
BEGIN TRY
 EXEC dbo.Enroll 1,1,1;
END TRY
BEGIN CATCH
 IF ERROR_NUMBER()<>2627 THROW;
 SELECT ERROR_MESSAGE() AS [Повторная запись];
END CATCH;
SELECT * FROM dbo.Courses;
SELECT * FROM dbo.Enrollments;
GO
-- 1.2. Ошибка записи в журнал отменит и перевод.
CREATE OR ALTER PROCEDURE dbo.MoveWithAudit @student int,@target int AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  DECLARE @old int;
  SELECT @old=IDGroup FROM dbo.Student WITH(UPDLOCK) WHERE IDStudent=@student;
  IF @old IS NULL THROW 51011,N'Студент не найден',1;
  UPDATE dbo.Student SET IDGroup=@target WHERE IDStudent=@student;
  INSERT dbo.AuditLog(IDStudent,OldGroup,NewGroup) VALUES(@student,@old,@target);
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK;
  THROW;
 END CATCH;
END;
GO
EXEC dbo.MoveWithAudit 4,3;
SELECT * FROM dbo.AuditLog;
-- 2.1. Статус 9 нарушает CHECK. Количество оценок останется прежним.
SET XACT_ABORT ON;
DECLARE @before int=(SELECT COUNT(*) FROM dbo.Progress);
BEGIN TRY
 BEGIN TRAN;
 INSERT dbo.Progress VALUES(1,N'Сети',3,'20260925');
 UPDATE dbo.Student SET [Status]=9 WHERE IDStudent=1;
 COMMIT;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 IF ERROR_NUMBER()<>547 THROW;
 SELECT ERROR_MESSAGE() AS [Ошибка статуса];
END CATCH;
SELECT @before AS [До],COUNT(*) AS [После] FROM dbo.Progress;
