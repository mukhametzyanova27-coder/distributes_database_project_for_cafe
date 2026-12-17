-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: МОСКВА, пользователь msk_cook (цех Москвы). Шаг 8. Права.
-- Ожидаем: цех видит отправленные и утвержденные заявки города, в т.ч. № 26,
-- и утверждает ее процедурой approve_order.
SET NAMES utf8mb4;
USE coffee;

SELECT O_ID AS Заявка, O_POINT AS Кофейня, O_STATUS AS Статус
FROM v_city_orders;

CALL approve_order(26);

SELECT O_ID AS Заявка, O_POINT AS Кофейня, O_STATUS AS Статус
FROM v_city_orders WHERE O_ID = 26;
