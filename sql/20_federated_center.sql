-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- Распределенный запрос: таблицы-ссылки FEDERATED на остатки городов.
-- Данные не копируются: при каждом запросе центр обращается к узлу города.
SET SESSION SQL_LOG_BIN = 0;
USE coffee;
DROP TABLE IF EXISTS Stock_msk, Stock_kzn;

CREATE TABLE Stock_msk (
  ST_POINT CHAR(3) NOT NULL, ST_ITEM INT NOT NULL,
  ST_QTY INT NOT NULL, ST_DATE DATETIME NOT NULL,
  PRIMARY KEY (ST_POINT, ST_ITEM)
) ENGINE = FEDERATED
  CONNECTION = 'mysql://fed:password@mysql-msk:3306/coffee/Stock';

CREATE TABLE Stock_kzn (
  ST_POINT CHAR(3) NOT NULL, ST_ITEM INT NOT NULL,
  ST_QTY INT NOT NULL, ST_DATE DATETIME NOT NULL,
  PRIMARY KEY (ST_POINT, ST_ITEM)
) ENGINE = FEDERATED
  CONNECTION = 'mysql://fed:password@mysql-kzn:3306/coffee/Stock';

-- Представление над двумя узлами: остатки выпечки по всей сети
CREATE OR REPLACE VIEW v_network_stock AS
  SELECT * FROM Stock_msk
  UNION ALL
  SELECT * FROM Stock_kzn;
