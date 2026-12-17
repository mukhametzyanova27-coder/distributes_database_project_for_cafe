#!/bin/bash
# Автор: Мухаметзянова Дильбар, группа БАСБ252
# Полное развертывание распределенной БД: bash setup.sh
set -e
cd "$(dirname "$0")"
source lib.sh

step() { echo; echo "=== $* ==="; }

if [ "$MODE" = docker ]; then
  step "1. Запуск трех серверов MySQL (центр, Москва, Казань)"
  chmod 644 conf/*.cnf
  docker compose up -d
fi

step "2. Ожидание готовности узлов (первый запуск ~1-2 минуты)"
for n in center msk kzn; do
  until sql $n -N -e "SELECT COUNT(*) FROM coffee.Cities" >/dev/null 2>&1; do
    printf "."; sleep 3
  done
  echo " $n готов"
done

step "3. Очистка журналов (старт репликации с чистого листа)"
for n in center msk kzn; do sql $n -e "RESET MASTER"; done

step "4. Настройка репликации"
adapt sql/10_replication_city.sql | sql msk
adapt sql/10_replication_city.sql | sql kzn
adapt sql/11_replication_center.sql | sql center
sleep 3

step "5. Загрузка справочников на центре -> репликация в города (РОК)"
sql center < data/center_nsi.sql
for n in msk kzn; do
  until [ "$(sql $n -N -e 'SELECT COUNT(*) FROM coffee.Employees' 2>/dev/null | tail -1)" = "22" ]; do printf "."; sleep 1; done
  echo " справочники доставлены на узел $n"
done

step "6. Загрузка данных городов -> консолидация чеков в центр (РКД)"
sql msk < data/msk.sql
sql kzn < data/kzn.sql
until [ "$(sql center -N -e 'SELECT COUNT(*) FROM coffee.Receipts' 2>/dev/null | tail -1)" = "80" ]; do printf "."; sleep 1; done
echo " в центре 80 чеков из двух городов"

step "7. FEDERATED-таблицы для распределенного запроса"
adapt sql/20_federated_center.sql | sql center

step "8. Состояние репликации"
for n in msk kzn; do
  echo "--- $n (источник: центр)"
  sql $n -e "SHOW REPLICA STATUS\G" | grep -E "Replica_IO_Running|Replica_SQL_Running:|Last_Error:" 
done
echo "--- center (каналы msk и kzn)"
sql center -e "SHOW REPLICA STATUS\G" | grep -E "Channel_Name|Replica_IO_Running|Replica_SQL_Running:|Last_Error:"

step "Готово. Отчеты: bash report.sh   Демонстрация: bash demo.sh"
