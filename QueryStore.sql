:ON ERROR EXIT
USE GS_Class;
GO
ALTER DATABASE GS_Class SET QUERY_STORE=ON;
ALTER DATABASE GS_Class SET QUERY_STORE (
 OPERATION_MODE=READ_WRITE, CLEANUP_POLICY=(STALE_QUERY_THRESHOLD_DAYS=30),
 DATA_FLUSH_INTERVAL_SECONDS=900,INTERVAL_LENGTH_MINUTES=60,MAX_STORAGE_SIZE_MB=1000,
 QUERY_CAPTURE_MODE=ALL,SIZE_BASED_CLEANUP_MODE=AUTO,MAX_PLANS_PER_QUERY=200);
GO
CREATE OR ALTER PROCEDURE dbo.GS_QS_Demo AS
 SELECT p.ProductID,p.Name,p.Price,SUM(o.Amount) AS OrderAmount
 FROM dbo.Products p JOIN dbo.Orders o ON o.OrderID=p.ProductID
 WHERE p.Name=N'Товар-777' GROUP BY p.ProductID,p.Name,p.Price;
GO
WAITFOR DELAY '00:00:02';
EXEC dbo.GS_QS_Demo;
EXEC dbo.GS_QS_Demo;
WAITFOR DELAY '00:00:03';
GO
EXEC sys.sp_query_store_flush_db;
SELECT * FROM sys.database_query_store_options;
DECLARE @q bigint,@p bigint;
SELECT TOP(1) @q=q.query_id,@p=p.plan_id
FROM sys.query_store_query_text t JOIN sys.query_store_query q ON q.query_text_id=t.query_text_id
JOIN sys.query_store_plan p ON p.query_id=q.query_id
WHERE q.object_id=OBJECT_ID(N'dbo.GS_QS_Demo') AND t.query_sql_text LIKE N'%dbo.Products%'
 AND p.is_forced_plan=0 AND NOT EXISTS(SELECT 1 FROM sys.query_store_plan z WHERE z.query_id=q.query_id AND z.is_forced_plan=1)
ORDER BY p.plan_id DESC;
IF @q IS NOT NULL
BEGIN
 EXEC sys.sp_query_store_force_plan @query_id=@q,@plan_id=@p;
 SELECT query_id,plan_id,is_forced_plan FROM sys.query_store_plan WHERE plan_id=@p;
 EXEC sys.sp_query_store_unforce_plan @query_id=@q,@plan_id=@p;
END
ELSE PRINT N'Подходящий план пока не найден. Повторите последний пакет.';
ALTER DATABASE GS_Class SET QUERY_STORE (QUERY_CAPTURE_MODE=AUTO);
SELECT desired_state_desc,actual_state_desc,query_capture_mode_desc FROM sys.database_query_store_options;
