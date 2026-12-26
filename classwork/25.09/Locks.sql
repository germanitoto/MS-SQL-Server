:ON ERROR EXIT
USE GS_Class;
GO
SET XACT_ABORT ON;
-- 1.3, 4.1. Активные транзакции и блокировки
BEGIN TRAN;
UPDATE dbo.Student SET [Status]=1 WHERE IDStudent=1;
SELECT st.session_id,t.transaction_id,t.transaction_begin_time,t.transaction_state
FROM sys.dm_tran_session_transactions st JOIN sys.dm_tran_active_transactions t ON t.transaction_id=st.transaction_id
WHERE st.session_id IN (SELECT session_id FROM sys.dm_exec_sessions WHERE database_id=DB_ID());
SELECT request_session_id,resource_type,request_mode,request_status
FROM sys.dm_tran_locks WHERE resource_database_id=DB_ID();
ROLLBACK;

-- 4.2. Конкурирующий запрос с UPDLOCK подождёт. Обычный SELECT совместим с U.
BEGIN TRAN;
SELECT * FROM dbo.Student WITH(UPDLOCK) WHERE IDStudent=1;
INSERT dbo.Progress VALUES(1,N'БД',5,'20260925');
SELECT resource_type,request_mode FROM sys.dm_tran_locks WHERE request_session_id=@@SPID;
ROLLBACK;
-- 4.3. Сравнение блокировок при переводе группы
BEGIN TRAN;
UPDATE dbo.Student SET IDGroup=2 WHERE IDGroup=1;
SELECT resource_type,request_mode FROM sys.dm_tran_locks WHERE request_session_id=@@SPID;
ROLLBACK;
BEGIN TRAN;
UPDATE dbo.Student WITH(TABLOCKX) SET IDGroup=2 WHERE IDGroup=1;
SELECT resource_type,request_mode FROM sys.dm_tran_locks WHERE request_session_id=@@SPID;
ROLLBACK;
-- 4.4. Сравнение маленького и большого обновлений
CREATE TABLE dbo.LockSample(ID int PRIMARY KEY, Qty int);
INSERT dbo.LockSample SELECT TOP (15000) ROW_NUMBER() OVER(ORDER BY a.object_id,b.object_id),0
FROM sys.all_objects a CROSS JOIN sys.all_objects b;
BEGIN TRAN;
UPDATE dbo.LockSample WITH(ROWLOCK) SET Qty=1 WHERE ID<=100;
SELECT resource_type,request_mode,COUNT(*) AS LocksBefore FROM sys.dm_tran_locks
WHERE request_session_id=@@SPID GROUP BY resource_type,request_mode;
UPDATE dbo.LockSample WITH(ROWLOCK) SET Qty=2;
SELECT resource_type,request_mode,COUNT(*) AS LocksAfter FROM sys.dm_tran_locks
WHERE request_session_id=@@SPID GROUP BY resource_type,request_mode;
ROLLBACK;
