-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 5. РОК: центр добавляет товар в меню и меняет цену.
-- Ожидаем: через 1-2 секунды товар и новая цена появятся в Москве и Казани.
SET NAMES utf8mb4;
USE coffee;

INSERT INTO Items VALUES (311, 'Пирожок с капустой', 3, 1, 'шт', 130, '1');
UPDATE Items SET I_PRICE = 140 WHERE I_ID = 311;
SELECT I_ID, I_NAME, I_PRICE FROM Items WHERE I_ID = 311;
