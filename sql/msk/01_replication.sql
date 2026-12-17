-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: МОСКВА. Шаг 1. Настройка РОК.
-- Город становится репликой центра. Из центра принимаются только справочники
-- (фильтр replicate-do-table в docker-compose.yml).
SET NAMES utf8mb4;
USE coffee;

CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-center',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'password';

START REPLICA;
