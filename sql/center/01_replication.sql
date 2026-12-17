-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 1. Настройка РКД (консолидации).
-- Центр становится репликой двух городов: по одному каналу на город.
-- Из городов принимаются только чеки (фильтр replicate-do-table в docker-compose.yml).
SET NAMES utf8mb4;
USE coffee;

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

-- Проверка: оба канала подключены (ожидается ON у msk и kzn)
SELECT CHANNEL_NAME AS Канал, SERVICE_STATE AS Состояние
FROM performance_schema.replication_connection_status;
