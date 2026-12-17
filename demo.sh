#!/bin/bash
# Автор: Мухаметзянова Дильбар, группа БАСБ252
# Пошаговая демонстрация для записи: bash demo.sh  (Enter - следующий шаг)
cd "$(dirname "$0")"; source lib.sh
pause() { [ -n "$NOPAUSE" ] || read -r -p $'\n[Enter - дальше] '; }
show() { echo; echo "--- [$1] $2"; echo "$3" | sed 's/^/    /'; sql $1 -t coffee -e "$3"; }
h() { echo; echo "=================================================================="; echo " $*"; echo "=================================================================="; }

h "ШАГ 1. РОК: центр добавляет товар в меню -> он появляется в городах"
show center "Центр: добавляем новую выпечку" \
  "INSERT INTO Items VALUES (311, 'Пирожок с капустой', 3, 1, 'шт', 130, '1');"
sleep 2
show msk "Москва: товар пришел из центра" "SELECT I_ID, I_NAME, I_PRICE FROM Items WHERE I_ID = 311;"
show kzn "Казань: товар пришел из центра" "SELECT I_ID, I_NAME, I_PRICE FROM Items WHERE I_ID = 311;"
show center "Центр: меняем цену" "UPDATE Items SET I_PRICE = 140 WHERE I_ID = 311;"
sleep 2
show kzn "Казань: новая цена" "SELECT I_ID, I_NAME, I_PRICE FROM Items WHERE I_ID = 311;"
pause

h "ШАГ 2. РКД: чеки городов консолидируются в центр, номера не конфликтуют"
show msk "Москва: бариста пробивает чек (номер выдает узел)" \
  "INSERT INTO Receipts (R_POINT, R_EMP, R_DT, R_PAY) VALUES ('M01', 4, NOW(), 'карта');
INSERT INTO Receipt_items VALUES (LAST_INSERT_ID(), 311, 2, 140);
SELECT R_ID AS 'Номер чека в Москве' FROM Receipts ORDER BY R_ID DESC LIMIT 1;"
show kzn "Казань: бариста пробивает чек в ту же секунду" \
  "INSERT INTO Receipts (R_POINT, R_EMP, R_DT, R_PAY) VALUES ('K01', 12, NOW(), 'СБП');
INSERT INTO Receipt_items VALUES (LAST_INSERT_ID(), 306, 3, 140);
SELECT R_ID AS 'Номер чека в Казани' FROM Receipts ORDER BY R_ID DESC LIMIT 1;"
sleep 2
show center "Центр: оба чека в консолидированной копии" \
  "SELECT r.R_ID, r.R_POINT, i.I_NAME, ri.RI_QTY, r.R_DT
FROM Receipts r JOIN Receipt_items ri ON ri.RI_RECEIPT = r.R_ID JOIN Items i ON i.I_ID = ri.RI_ITEM
ORDER BY r.R_ID DESC LIMIT 2;"
show kzn "Казань: московского чека здесь нет (фрагментация по городу)" \
  "SELECT COUNT(*) AS 'Чеков Москвы в Казани' FROM Receipts WHERE R_POINT LIKE 'M%';"
pause

h "ШАГ 3. Распределенный запрос: где есть выпечка (центр читает остатки городов)"
Q="SELECT i.I_NAME AS Выпечка, p.PT_NAME AS Кофейня, s.ST_QTY AS Остаток
FROM v_network_stock s JOIN Items i ON i.I_ID = s.ST_ITEM JOIN Points p ON p.PT_ID = s.ST_POINT
WHERE s.ST_ITEM = 302 AND s.ST_QTY > 0 ORDER BY s.ST_QTY DESC;"
show center "Центр: распределенный запрос к узлам Москвы и Казани" "$Q"
show kzn "Казань: на Кремлевской распродали миндальные круассаны" \
  "UPDATE Stock SET ST_QTY = 0, ST_DATE = NOW() WHERE ST_POINT = 'K02' AND ST_ITEM = 302;"
show center "Центр: тот же запрос сразу видит изменение (данные не копируются)" "$Q"
pause

h "ШАГ 4. Права через представления и GRANT"
echo; echo "--- [msk] Управляющий M01 (m01_manager): видит только заявки своей кофейни в статусе 'создана'"
sqlu msk m01_manager -t -e "SELECT O_ID, O_POINT, O_CREATED, O_STATUS FROM v_my_orders;"
echo; echo "--- [msk] Попытка прочитать таблицу напрямую"
sqlu msk m01_manager -e "SELECT * FROM Bake_orders;"
ID=$(sqlu msk m01_manager -N -e "SELECT MIN(O_ID) FROM v_my_orders;" | tail -1)
echo; echo "--- [msk] Управляющий отправляет заявку $ID в цех процедурой send_order"
sqlu msk m01_manager -e "CALL send_order($ID);"
sqlu msk m01_manager -t -e "SELECT O_ID, O_POINT, O_STATUS FROM v_my_orders;"
echo "    Заявка $ID исчезла из представления управляющего - изменить ее он больше не может"
echo; echo "--- [msk] Цех Москвы (msk_cook) видит отправленные заявки и утверждает"
sqlu msk msk_cook -t -e "SELECT O_ID, O_POINT, O_STATUS FROM v_city_orders;"
sqlu msk msk_cook -e "CALL approve_order($ID);"
sqlu msk msk_cook -t -e "SELECT O_ID, O_POINT, O_STATUS FROM v_city_orders WHERE O_ID = $ID;"
pause

h "ШАГ 5. Состояние репликации"
for n in msk kzn center; do
  echo; echo "--- [$n]"
  sql $n -e "SHOW REPLICA STATUS\G" | grep -E "Channel_Name|Source_Host|Replica_IO_Running|Replica_SQL_Running:|Replicate_Do_Table"
done
echo; echo "Демонстрация завершена."
