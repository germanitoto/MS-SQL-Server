-- Открыть через проверку подлинности Windows в отдельном подключении.
-- Скрипт проверяет текущий вход, ничего не создаёт.
SELECT ORIGINAL_LOGIN() AS LoginName,SUSER_SNAME() AS CurrentLogin,
 CONNECTIONPROPERTY('auth_scheme') AS AuthScheme,DB_NAME() AS DatabaseName,
 USER_NAME() AS DatabaseUser,IS_ROLEMEMBER('db_datareader') AS ReaderMember,
 CASE WHEN CONVERT(nvarchar(40),CONNECTIONPROPERTY('auth_scheme')) IN ('NTLM','KERBEROS')
 AND ORIGINAL_LOGIN()=SUSER_SNAME() THEN N'Вход Windows подтверждён'
 ELSE N'Вход Windows не подтверждён' END AS [Результат];
