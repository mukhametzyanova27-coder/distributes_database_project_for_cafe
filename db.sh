#!/bin/bash
# Автор: Мухаметзянова Дильбар, группа БАСБ252
# Открыть консоль MySQL узла: bash db.sh center | msk | kzn
cd "$(dirname "$0")"; source lib.sh
node=${1:-center}
if [ "$MODE" = local ]; then
  mysql --default-character-set=utf8mb4 -uroot -h127.0.0.1 -P$(port $node) coffee
else
  docker exec -it mysql-$node mysql --default-character-set=utf8mb4 -h127.0.0.1 -uroot -ppassword coffee
fi
