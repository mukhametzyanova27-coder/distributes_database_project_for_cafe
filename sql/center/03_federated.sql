-- Автор: Мухаметзянова Дильбар, группа БАСБ252
-- УЗЕЛ: ЦЕНТР. Шаг 3. Подготовка распределенного запроса.
-- Таблицы FEDERATED - ссылки на таблицы остатков в городах. Данные не копируются:
-- при каждом запросе центр обращается к узлу города.
SET NAMES utf8mb4;
USE coffee;

SET SESSION SQL_LOG_BIN = 0;
DROP VIEW IF EXISTS v_network_stock;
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

-- Остатки выпечки по всей сети: объединение данных двух узлов
CREATE VIEW v_network_stock AS
  SELECT * FROM Stock_msk
  UNION ALL
  SELECT * FROM Stock_kzn;

SELECT COUNT(*) AS 'Строк остатков, полученных с узлов городов' FROM v_network_stock;

SET SESSION SQL_LOG_BIN = 1;
