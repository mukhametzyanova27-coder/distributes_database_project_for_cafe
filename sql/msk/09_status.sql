-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: МОСКВА. Шаг 9. Состояние репликации из центра.
-- Ожидаем: Replica_IO_Running и Replica_SQL_Running = Yes, Last_Error пустой.
SET NAMES utf8mb4;
USE coffee;

SHOW REPLICA STATUS\G
