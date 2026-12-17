-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: КАЗАНЬ. Шаг 6. РКД: бариста кофейни K01 пробивает чек.
-- Номер чека выдает сам узел (чередование: шаг 3, смещение = номер узла).
-- Ожидаем: новый номер чека; через 1-2 секунды чек появится в центре.
SET NAMES utf8mb4;
USE coffee;

INSERT INTO Receipts (R_POINT, R_EMP, R_DT, R_PAY) VALUES ('K01', 12, NOW(), 'СБП');
INSERT INTO Receipt_items VALUES (LAST_INSERT_ID(), 306, 3, 140);
SELECT R_ID AS Номер_чека, R_POINT AS Кофейня, R_DT AS Время
FROM Receipts ORDER BY R_ID DESC LIMIT 1;

-- Чеки другого города сюда не попадают (фрагментация по городу)
SELECT COUNT(*) AS 'Чеков другого города на этом узле'
FROM Receipts WHERE R_POINT NOT LIKE 'K%';
