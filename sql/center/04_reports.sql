-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 4. Отчеты по консолидированной копии и распределенный запрос.
SET NAMES utf8mb4;
USE coffee;

-- Отчет 1. Выручка сети по городам и кофейням (результат РКД)
SELECT c.CT_NAME AS Город, p.PT_NAME AS Кофейня,
       COUNT(DISTINCT r.R_ID) AS Чеков,
       SUM(ri.RI_QTY * ri.RI_PRICE) AS Выручка
FROM Receipts r
JOIN Receipt_items ri ON ri.RI_RECEIPT = r.R_ID
JOIN Points p ON p.PT_ID = r.R_POINT
JOIN Cities c ON c.CT_ID = p.PT_CITY
WHERE r.R_STATUS <> 'отменен'
GROUP BY c.CT_NAME, p.PT_NAME
ORDER BY c.CT_NAME, p.PT_NAME;

-- Отчет 2. Топ-5 товаров сети по выручке
SELECT i.I_NAME AS Товар, cat.C_NAME AS Категория,
       SUM(ri.RI_QTY) AS Продано, SUM(ri.RI_QTY * ri.RI_PRICE) AS Выручка
FROM Receipt_items ri
JOIN Items i ON i.I_ID = ri.RI_ITEM
JOIN Categories cat ON cat.C_ID = i.I_CAT
GROUP BY i.I_NAME, cat.C_NAME
ORDER BY Выручка DESC
LIMIT 5;

-- Отчет 3. Чередование ключей: номера чеков двух городов не пересекаются
SELECT CASE R_ID % 3 WHEN 2 THEN 'Москва (2, 5, 8, ...)'
                     WHEN 0 THEN 'Казань (3, 6, 9, ...)' END AS Узел,
       COUNT(*) AS Чеков, MIN(R_ID) AS Первый_номер, MAX(R_ID) AS Последний_номер
FROM Receipts GROUP BY Узел;

-- Отчет 4. Распределенный запрос: где сейчас есть миндальный круассан
SELECT i.I_NAME AS Выпечка, c.CT_NAME AS Город, p.PT_NAME AS Кофейня, s.ST_QTY AS Остаток
FROM v_network_stock s
JOIN Items i  ON i.I_ID = s.ST_ITEM
JOIN Points p ON p.PT_ID = s.ST_POINT
JOIN Cities c ON c.CT_ID = p.PT_CITY
WHERE i.I_NAME = 'Круассан миндальный' AND s.ST_QTY > 0
ORDER BY s.ST_QTY DESC;
