-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 6. Проверка РКД: новые чеки обоих городов в консолидированной копии.
-- Ожидаем: два последних чека - из Москвы и из Казани, номера разные.
SET NAMES utf8mb4;
USE coffee;

SELECT r.R_ID AS Номер, r.R_POINT AS Кофейня, i.I_NAME AS Товар, ri.RI_QTY AS Кол_во, r.R_DT AS Время
FROM Receipts r
JOIN Receipt_items ri ON ri.RI_RECEIPT = r.R_ID
JOIN Items i ON i.I_ID = ri.RI_ITEM
ORDER BY r.R_ID DESC
LIMIT 2;

SELECT COUNT(*) AS 'Всего чеков в центре' FROM Receipts;
