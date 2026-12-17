-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- РОК: узел города становится репликой центра (справочники НСИ).
-- Какие таблицы принимать - задано в conf/<город>.cnf (replicate-do-table).
STOP REPLICA;
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-center',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'password';
START REPLICA;
