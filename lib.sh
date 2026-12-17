# Общие функции. Переменная MODE=docker (по умолчанию) или local (для проверки без Docker).
# Автор: Мухаметзянова Дильбар, группа БАСБ252
MODE=${MODE:-docker}
set -o pipefail
# Порт узла на хост-машине
port() { case $1 in center) echo 3308;; msk) echo 3306;; kzn) echo 3307;; esac; }
# sql <узел> [опции mysql]  - выполнить SQL на узле (из stdin или -e)
sql() {
  local node=$1; shift
  if [ "$MODE" = local ]; then
    mysql --default-character-set=utf8mb4 -uroot -h127.0.0.1 -P$(port $node) "$@"
  else
    docker exec -i mysql-$node mysql --default-character-set=utf8mb4 -h127.0.0.1 -uroot -ppassword "$@" 2>&1 | { grep -v "Using a password" || true; }
  fi
}
# В локальном режиме имена хостов Docker заменяются на 127.0.0.1 и порты
adapt() {
  if [ "$MODE" = local ]; then
    sed -e "s/SOURCE_HOST = 'mysql-center',/SOURCE_HOST = '127.0.0.1', SOURCE_PORT = 3308,/" \
        -e "s/SOURCE_HOST = 'mysql-msk',/SOURCE_HOST = '127.0.0.1', SOURCE_PORT = 3306,/" \
        -e "s/SOURCE_HOST = 'mysql-kzn',/SOURCE_HOST = '127.0.0.1', SOURCE_PORT = 3307,/" \
        -e "s/@mysql-msk:3306/@127.0.0.1:3306/" -e "s/@mysql-kzn:3306/@127.0.0.1:3307/" "$1"
  else
    cat "$1"
  fi
}
# sqlu <узел> <пользователь> [опции]  - выполнить SQL от имени пользователя (проверка прав)
sqlu() {
  local node=$1 user=$2; shift 2
  if [ "$MODE" = local ]; then
    mysql --default-character-set=utf8mb4 -u$user -ppassword -h127.0.0.1 -P$(port $node) coffee "$@" 2>&1 | { grep -v "Using a password" || true; }
  else
    docker exec -i mysql-$node mysql --default-character-set=utf8mb4 -h127.0.0.1 -u$user -ppassword coffee "$@" 2>&1 | { grep -v "Using a password" || true; }
  fi
}
