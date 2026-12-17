-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: МОСКВА, пользователь m01_manager (управляющий кофейней M01). Шаг 8. Права.
-- Ожидаем: видна только заявка своей кофейни в статусе 'создана' (№ 26);
-- после send_order она исчезает из представления.
SET NAMES utf8mb4;
USE coffee;

SELECT O_ID AS Заявка, O_POINT AS Кофейня, O_CREATED AS Создана, O_STATUS AS Статус
FROM v_my_orders;

CALL send_order(26);

SELECT O_ID AS Заявка, O_POINT AS Кофейня, O_STATUS AS Статус
FROM v_my_orders;

-- Прямой доступ к таблице запрещен. Ожидаем ERROR 1142 (SELECT command denied)
SELECT * FROM Bake_orders;
