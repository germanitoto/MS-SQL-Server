:ON ERROR EXIT
USE master;
GO
-- SQL Server 2022. Исходная база создана скриптом 00-Setup.
SELECT name,state_desc,recovery_model_desc,compatibility_level,collation_name
FROM sys.databases WHERE name=N'GS_Class';
SELECT name,physical_name,size/128.0 AS SizeMB FROM sys.master_files WHERE database_id=DB_ID('GS_Class');
DECLARE @dir nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath')),
 @data nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultDataPath')),
 @log nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultLogPath')),
 @db sysname=N'GS_Class_Copy_'+LEFT(CONVERT(varchar(36),NEWID()),8),
 @file nvarchar(4000),@mdf nvarchar(4000),@ldf nvarchar(4000),@dn sysname,@ln sysname;
IF DB_ID('GS_Class') IS NULL OR DB_ID(@db) IS NOT NULL OR @dir IS NULL OR @data IS NULL OR @log IS NULL
 THROW 51000,N'Проверьте исходную базу и стандартные каталоги экземпляра',1;
IF (SELECT COUNT(*) FROM sys.master_files WHERE database_id=DB_ID('GS_Class'))<>2
 THROW 51000,N'Ожидается один файл данных и один журнал',1;
SELECT @dn=name FROM sys.master_files WHERE database_id=DB_ID('GS_Class') AND type=0;
SELECT @ln=name FROM sys.master_files WHERE database_id=DB_ID('GS_Class') AND type=1;
DECLARE @sep nchar(1)=IIF(LEFT(@dir,1)='/',N'/',N'\');
SET @file=CONCAT(@dir,IIF(RIGHT(@dir,1)=@sep,'',@sep),@db,'.bak');
SET @mdf=CONCAT(@data,IIF(RIGHT(@data,1)=@sep,'',@sep),@db,'.mdf');
SET @ldf=CONCAT(@log,IIF(RIGHT(@log,1)=@sep,'',@sep),@db,'_log.ldf');
SELECT @file AS BackupFile,@db AS RestoredDatabase;
BACKUP DATABASE GS_Class TO DISK=@file WITH COPY_ONLY,CHECKSUM,STATS=10;
RESTORE VERIFYONLY FROM DISK=@file WITH CHECKSUM;
RESTORE FILELISTONLY FROM DISK=@file;
-- NORECOVERY оставляет копию доступной для следующих этапов восстановления.
RESTORE DATABASE @db FROM DISK=@file WITH MOVE @dn TO @mdf,MOVE @ln TO @ldf,NORECOVERY,CHECKSUM;
SELECT name,state_desc FROM sys.databases WHERE name=@db;
RESTORE DATABASE @db WITH RECOVERY;
SELECT name,state_desc FROM sys.databases WHERE name=@db;
-- REPLACE применяется только к созданной выше копии.
IF DB_ID(@db) IS NULL OR @db='GS_Class' THROW 51000,N'Копия не создана',1;
RESTORE DATABASE @db FROM DISK=@file WITH REPLACE,RECOVERY,CHECKSUM,MOVE @dn TO @mdf,MOVE @ln TO @ldf;
DECLARE @sql nvarchar(max)=N'SELECT (SELECT COUNT(*) FROM GS_Class.dbo.Student) AS OriginalCount,
 (SELECT COUNT(*) FROM '+QUOTENAME(@db)+N'.dbo.Student) AS CopyCount;';
EXEC sys.sp_executesql @sql;
