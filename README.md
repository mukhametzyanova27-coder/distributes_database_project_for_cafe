# Распределенная база данных сети кофеен «Зерна у дома»

Автор: Мухаметзянова Дильбар, группа БАСБ252

Дисциплина: «Распределенные базы данных и сетевые вычисления», домашнее задание 2

## О проекте

Сеть кофеен самовывоза работает в двух городах — Москве и Казани. В каждом городе
несколько кофеен и свой цех выпечки. Головной офис (центр) задает концепцию сети:
меню, категории, цены, штатное расписание. Продажи, остатки и заявки на выпечку
возникают в городах.

Узел распределенной БД — город. Всего три узла, каждый — отдельный сервер MySQL 8.0
в контейнере Docker:

| Узел   | Контейнер    | Порт | Что хранит |
|--------|--------------|------|------------|
| Центр  | mysql-center | 3308 | справочники (основная копия), чеки всех городов (консолидированная копия) |
| Москва | mysql-msk    | 3306 | справочники (реплика), чеки, остатки и заявки кофеен M01, M02 |
| Казань | mysql-kzn    | 3307 | справочники (реплика), чеки, остатки и заявки кофеен K01, K02 |

## Что реализовано

| Метод | Таблицы | Направление |
|-------|---------|-------------|
| Репликация с основной копией (РОК) | Cities, Points, Categories, Items, Posts, Employees | центр → Москва, Казань |
| Горизонтальная фрагментация + репликация с консолидацией (РКД) | Receipts, Receipt_items | Москва, Казань → центр |
| Распределенный запрос (FEDERATED) | Stock | центр читает остатки с узлов городов |
| Права через представления и GRANT | Bake_orders, Order_items | локально в городе |

Номера чеков и заявок не конфликтуют при консолидации: каждый узел выдает их с шагом 3
(`auto_increment_increment = 3`), начиная со своего номера (`auto_increment_offset`):
центр — 1, 4, 7…; Москва — 2, 5, 8…; Казань — 3, 6, 9….

## Структура репозитория

```
docker-compose.yml          три сервера MySQL и настройки каждого узла
init/                       схема БД, создается автоматически при первом запуске
  center/01_schema.sql        таблицы центра, пользователь репликации
  msk/01_schema.sql           таблицы Москвы, представления, процедуры, пользователи
  kzn/01_schema.sql           таблицы Казани, представления, процедуры, пользователи
sql/                        SQL-скрипты, выполняются вручную на нужном узле
  center/                     скрипты центра
  msk/                        скрипты Москвы
  kzn/                        скрипты Казани
```

Номер в начале имени скрипта — номер шага. Внутри контейнера папка `sql/`
доступна как `/scripts`.

| Шаг | Узел | Скрипт | Что делает |
|-----|------|--------|------------|
| 1 | центр | `01_replication.sql` | два канала репликации из Москвы и Казани (РКД) |
| 1 | Москва, Казань | `01_replication.sql` | репликация из центра (РОК) |
| 2 | центр | `02_nsi_data.sql` | справочники: 2 города, 4 кофейни, 23 товара, 22 сотрудника |
| 2 | Москва, Казань | `02_data.sql` | по 40 чеков, 20 строк остатков, 10 заявок |
| 3 | центр | `03_federated.sql` | FEDERATED-таблицы для распределенного запроса |
| 4 | центр | `04_reports.sql` | сводные отчеты по сети |
| 5 | центр → города | `05_new_item.sql`, `05_check_item.sql` | проверка РОК: новый товар и цена |
| 6 | города → центр | `06_new_receipt.sql`, `06_check_receipts.sql` | проверка РКД: новые чеки |
| 7 | центр, Казань | `07_network_stock.sql`, `07_sell_out.sql` | проверка распределенного запроса |
| 8 | Москва | `08_manager.sql`, `08_cook.sql` | проверка прав управляющего и цеха |
| 9 | все | `09_status.sql` | состояние репликации |

## Запуск в GitHub Codespaces

Ничего устанавливать не нужно: Docker уже есть в Codespaces.

1. На странице репозитория: **Code → Codespaces → Create codespace on main**.
2. В терминале запустить три узла и дождаться готовности (1–2 минуты):

   ```
   docker compose up -d --wait
   ```

3. Открыть три терминала (кнопка «+» на панели терминала) и в каждом подключиться
   к своему узлу:

   ```
   docker exec -it -e LANG=C.UTF-8 mysql-center mysql -uroot -ppassword --default-character-set=utf8mb4 coffee
   docker exec -it -e LANG=C.UTF-8 mysql-msk    mysql -uroot -ppassword --default-character-set=utf8mb4 coffee
   docker exec -it -e LANG=C.UTF-8 mysql-kzn    mysql -uroot -ppassword --default-character-set=utf8mb4 coffee
   ```

4. Выполнять скрипты по шагам командой `SOURCE` в консоли нужного узла:

   ```
   -- центр
   SOURCE /scripts/center/01_replication.sql
   -- Москва
   SOURCE /scripts/msk/01_replication.sql
   -- Казань
   SOURCE /scripts/kzn/01_replication.sql
   -- центр
   SOURCE /scripts/center/02_nsi_data.sql
   -- Москва
   SOURCE /scripts/msk/02_data.sql
   -- Казань
   SOURCE /scripts/kzn/02_data.sql
   -- центр
   SOURCE /scripts/center/03_federated.sql
   SOURCE /scripts/center/04_reports.sql
   ```

   Шаги 5–9 — проверка работы, порядок в таблице выше.

5. Шаг 8 выполняется от имени пользователей с ограниченными правами. Подключение:

   ```
   docker exec -it -e LANG=C.UTF-8 mysql-msk mysql -um01_manager -ppassword --default-character-set=utf8mb4 coffee
   docker exec -it -e LANG=C.UTF-8 mysql-msk mysql -umsk_cook    -ppassword --default-character-set=utf8mb4 coffee
   ```

Выход из консоли MySQL — `exit`.

## Демонстрация: три кейса

Запросы вставляются в консоль MySQL нужного узла после подготовки (шаги 1–3).

**Кейс 1. РОК — товар из центра появляется в городах**

```sql
-- центр
INSERT INTO Items VALUES (311, 'Пирожок с капустой', 3, 1, 'шт', 130, '1');
UPDATE Items SET I_PRICE = 140 WHERE I_ID = 311;
-- Москва и Казань: ожидаем товар 311 с ценой 140
SELECT I_ID, I_NAME, I_PRICE FROM Items WHERE I_ID = 311;
```

**Кейс 2. РКД — чеки городов собираются в центре**

```sql
-- Москва
INSERT INTO Receipts (R_POINT, R_EMP, R_DT, R_PAY)
  VALUES ('M01', 4, NOW(), 'карта');
INSERT INTO Receipt_items VALUES (LAST_INSERT_ID(), 311, 2, 140);
-- Казань
INSERT INTO Receipts (R_POINT, R_EMP, R_DT, R_PAY)
  VALUES ('K01', 12, NOW(), 'СБП');
INSERT INTO Receipt_items VALUES (LAST_INSERT_ID(), 306, 3, 140);
-- центр: ожидаем чеки № 122 (M01) и № 123 (K01)
SELECT R_ID, R_POINT, R_DT FROM Receipts ORDER BY R_ID DESC LIMIT 2;
```

**Кейс 3. Распределенный запрос — центр читает остатки городов**

```sql
-- центр: M01 25, M02 25, K01 23, K02 7
SELECT ST_POINT, ST_QTY FROM v_network_stock WHERE ST_ITEM = 302;
-- Казань
UPDATE Stock SET ST_QTY = 0 WHERE ST_POINT = 'K02' AND ST_ITEM = 302;
-- центр: у K02 теперь 0
SELECT ST_POINT, ST_QTY FROM v_network_stock WHERE ST_ITEM = 302;
```

Те же проверки с подробным выводом есть в скриптах 05–07, проверка прав — в скриптах 08.

## Повторный запуск с чистыми данными

```
docker compose down -v
docker compose up -d --wait
```

После этого все шаги выполняются заново, начиная с шага 1.

## Технические решения

- **Фильтры репликации** (`--replicate-do-table` в `docker-compose.yml`): город принимает
  из центра только справочники, центр принимает из городов только чеки. Поэтому чеки
  Москвы не попадают в Казань, хотя проходят через центр.
- **Схема не реплицируется.** Каждый узел создает свои таблицы сам (`SET SQL_LOG_BIN = 0`
  в `init/*/01_schema.sql`); реплицируются только данные.
- **Распределенный запрос.** Таблицы `Stock_msk` и `Stock_kzn` на центре — ссылки
  FEDERATED на таблицы остатков городов; представление `v_network_stock` объединяет их.
- **Права.** Управляющий кофейней работает только через представление `v_my_orders`
  (заявки своей кофейни в статусе «создана») и процедуру `send_order`; цех — через
  `v_city_orders` и `approve_order`. Прав на саму таблицу `Bake_orders` у них нет.
