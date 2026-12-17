-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 7. Распределенный запрос: где есть миндальный круассан (товар 302).
-- Данные читаются прямо с узлов Москвы и Казани.
SET NAMES utf8mb4;
USE coffee;

SELECT i.I_NAME AS Выпечка, p.PT_NAME AS Кофейня, s.ST_QTY AS Остаток, s.ST_DATE AS Обновлено
FROM v_network_stock s
JOIN Items i  ON i.I_ID = s.ST_ITEM
JOIN Points p ON p.PT_ID = s.ST_POINT
WHERE s.ST_ITEM = 302 AND s.ST_QTY > 0
ORDER BY s.ST_QTY DESC;
