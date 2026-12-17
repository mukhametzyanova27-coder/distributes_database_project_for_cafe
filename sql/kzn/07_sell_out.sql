-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: КАЗАНЬ. Шаг 7. В кофейне K02 (Кремлевская) распродали миндальные круассаны.
-- Ожидаем: после этого запрос 07_network_stock.sql в центре не покажет K02.
SET NAMES utf8mb4;
USE coffee;

UPDATE Stock SET ST_QTY = 0, ST_DATE = NOW()
WHERE ST_POINT = 'K02' AND ST_ITEM = 302;

SELECT ST_POINT AS Кофейня, ST_ITEM AS Товар, ST_QTY AS Остаток
FROM Stock WHERE ST_ITEM = 302;
