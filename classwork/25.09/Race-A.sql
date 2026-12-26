:ON ERROR EXIT
USE GS_Class;
GO
-- Отдельные окна. Сначала A, затем B в течение 10 секунд.
SET XACT_ABORT ON;
SET LOCK_TIMEOUT 30000;
-- Намеренно ошибочная проверка без удержания блокировки до записи.
BEGIN TRAN;
DECLARE @left int=(SELECT FreeSeats FROM dbo.Courses WHERE CourseID=2);
IF @left>0
BEGIN
 WAITFOR DELAY '00:00:12';
 INSERT dbo.Enrollments VALUES(2,1,1);
 UPDATE dbo.Courses SET FreeSeats=@left-1 WHERE CourseID=2;
END;
COMMIT;
SELECT * FROM dbo.Enrollments WHERE CourseID=2;
SET LOCK_TIMEOUT -1;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
