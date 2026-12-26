:ON ERROR EXIT
USE GS_Class;
GO
CREATE TABLE dbo.Teacher(Teacher int PRIMARY KEY, Teacher_Name nvarchar(80) NOT NULL);
INSERT dbo.Teacher VALUES (1,N'Сергей Волков'),(2,N'Анна Белова');
ALTER TABLE dbo.Teacher ADD BDATE date NOT NULL
 CONSTRAINT DF_Teacher_BDate DEFAULT ('19600101') WITH VALUES;
GO
INSERT dbo.Teacher(Teacher,Teacher_Name) VALUES (3,N'Иван Ефимов');
SELECT * FROM dbo.Teacher ORDER BY Teacher;
EXEC sys.sp_help N'dbo.Teacher';
