:ON ERROR EXIT
USE GS_Class;
GO
DECLARE @n int=(SELECT COUNT(*) FROM dbo.Student WHERE IDGroup=1);
WHILE @n<24
BEGIN
 INSERT dbo.Student([Name],Email,IDGroup,AdmissionYear)
 VALUES(CONCAT(N'Студент ',@n),CONCAT('fill',@n,'@example.org'),1,2026);
 SET @n+=1;
END;
SELECT COUNT(*) AS StudentsBefore FROM dbo.Student WHERE IDGroup=1;
