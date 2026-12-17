-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- РКД: центр собирает чеки из двух городов через два канала.
-- Какие таблицы принимать - задано в conf/center.cnf (replicate-do-table).
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-msk',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'password'
  FOR CHANNEL 'msk';
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-kzn',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'password'
  FOR CHANNEL 'kzn';
START REPLICA FOR CHANNEL 'msk';
START REPLICA FOR CHANNEL 'kzn';
