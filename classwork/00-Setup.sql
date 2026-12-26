:ON ERROR EXIT
USE master;
GO
IF DB_ID('GS_Class') IS NOT NULL THROW 51000,N'База GS_Class занята. Используйте чистый учебный экземпляр.',1;
GO
CREATE DATABASE GS_Class;
GO
USE GS_Class;
GO
CREATE TABLE dbo.StudyGroups(IDGroup int PRIMARY KEY, Title nvarchar(30) UNIQUE NOT NULL);
CREATE TABLE dbo.Student(
 IDStudent int IDENTITY PRIMARY KEY, [Name] nvarchar(120) NOT NULL,
 Email nvarchar(120) NOT NULL UNIQUE, IDGroup int NOT NULL REFERENCES dbo.StudyGroups,
 AdmissionYear smallint NOT NULL, BDay date NULL,
 [Status] int NOT NULL DEFAULT 0 CHECK([Status] IN (0,1))
);
CREATE INDEX IX_Group ON dbo.Student(IDGroup,IDStudent);
CREATE TABLE dbo.Progress(
 GradeID int IDENTITY PRIMARY KEY, IDStudent int NOT NULL REFERENCES dbo.Student,
 SubjectName nvarchar(50) NOT NULL, Note tinyint NOT NULL CHECK(Note BETWEEN 2 AND 5), PDate date NOT NULL
);
CREATE TABLE dbo.Scholarships(
 student_id int REFERENCES dbo.Student, amount int NOT NULL, assigned_date date NOT NULL,
 PRIMARY KEY(student_id,assigned_date)
);
INSERT dbo.StudyGroups VALUES(1,N'РПО-1'),(2,N'РПО-2'),(3,N'РПО-3');
INSERT dbo.Student([Name],Email,IDGroup,AdmissionYear) VALUES
(N'Ирина Орлова','irina@example.org',1,2024),(N'Егор Зотов','egor@example.org',1,2024),
(N'Илья Усов','ilya@example.org',2,2025),(N'Анна Миронова','anna@example.org',2,2025);
INSERT dbo.Progress VALUES
(1,N'БД',5,'20260901'),(1,N'Сети',4,'20260902'),(1,N'БД',4,'20260903'),(1,N'Сети',5,'20260904'),
(2,N'БД',4,'20260901'),(2,N'Сети',4,'20260902'),(3,N'БД',3,'20260902');
GO
