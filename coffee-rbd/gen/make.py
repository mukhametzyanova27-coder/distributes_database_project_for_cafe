# Автор: Мухаметзянова Дильбар, группа БАСБ252
"""Генерирует SQL-скрипты схемы и тестовых данных для трех узлов."""
import random, datetime, os

random.seed(42)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def w(path, text):
    with open(os.path.join(ROOT, path), "w", encoding="utf-8") as f:
        f.write(text)

# ---------------------------------------------------------------- схема
NSI = """
-- ===== НСИ: ведется в центре, реплицируется в города (РОК) =====
CREATE TABLE Cities (
  CT_ID   CHAR(3)     PRIMARY KEY,
  CT_NAME VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE Points (
  PT_ID      CHAR(3)      PRIMARY KEY,
  PT_CITY    CHAR(3)      NOT NULL,
  PT_NAME    VARCHAR(50)  NOT NULL UNIQUE,
  PT_ADDRESS VARCHAR(100) NOT NULL,
  PT_OPEN    DATE         NOT NULL,
  PT_CLOSE   DATE,
  CONSTRAINT fk_pt_city FOREIGN KEY (PT_CITY) REFERENCES Cities (CT_ID),
  CONSTRAINT ck_pt_dates CHECK (PT_CLOSE IS NULL OR PT_CLOSE > PT_OPEN)
);

CREATE TABLE Categories (
  C_ID    INT         PRIMARY KEY,
  C_NAME  VARCHAR(30) NOT NULL UNIQUE,
  C_STOCK CHAR(1)     NOT NULL DEFAULT '0',
  CONSTRAINT ck_c_stock CHECK (C_STOCK IN ('0','1'))
);

CREATE TABLE Items (
  I_ID     INT          PRIMARY KEY,
  I_NAME   VARCHAR(60)  NOT NULL UNIQUE,
  I_CAT    INT          NOT NULL,
  I_SIZE   INT          NOT NULL,
  I_UNIT   VARCHAR(3)   NOT NULL,
  I_PRICE  DECIMAL(7,2) NOT NULL,
  I_ACTIVE CHAR(1)      NOT NULL DEFAULT '1',
  CONSTRAINT fk_i_cat FOREIGN KEY (I_CAT) REFERENCES Categories (C_ID),
  CONSTRAINT ck_i_size  CHECK (I_SIZE > 0),
  CONSTRAINT ck_i_unit  CHECK (I_UNIT IN ('мл','г','шт')),
  CONSTRAINT ck_i_price CHECK (I_PRICE > 0)
);

CREATE TABLE Posts (
  P_NAME   VARCHAR(30)  PRIMARY KEY,
  P_SALARY DECIMAL(8,2) NOT NULL,
  P_BEGIN  DATE         NOT NULL,
  P_END    DATE,
  CONSTRAINT ck_p_dates CHECK (P_END IS NULL OR P_END > P_BEGIN)
);

CREATE TABLE Employees (
  E_ID    INT         PRIMARY KEY,
  E_LNAME VARCHAR(30) NOT NULL,
  E_FNAME VARCHAR(40) NOT NULL,
  E_POST  VARCHAR(30) NOT NULL,
  E_POINT CHAR(3),                 -- NULL для офиса и цеха
  E_CITY  CHAR(3)     NOT NULL,
  E_HIRED DATE        NOT NULL,
  E_LOGIN VARCHAR(30) UNIQUE,
  CONSTRAINT fk_e_post  FOREIGN KEY (E_POST)  REFERENCES Posts (P_NAME),
  CONSTRAINT fk_e_point FOREIGN KEY (E_POINT) REFERENCES Points (PT_ID),
  CONSTRAINT fk_e_city  FOREIGN KEY (E_CITY)  REFERENCES Cities (CT_ID)
);
"""

RECEIPTS = """
-- ===== Продажи: ведутся в городе, консолидируются в центр (РКД) =====
CREATE TABLE Receipts (
  R_ID     INT AUTO_INCREMENT PRIMARY KEY,   -- чередование ПК по узлам
  R_POINT  CHAR(3)     NOT NULL,
  R_EMP    INT         NOT NULL,
  R_DT     DATETIME    NOT NULL,
  R_PAY    VARCHAR(10) NOT NULL,
  R_STATUS VARCHAR(10) NOT NULL DEFAULT 'оплачен',
  CONSTRAINT fk_r_point FOREIGN KEY (R_POINT) REFERENCES Points (PT_ID),
  CONSTRAINT fk_r_emp   FOREIGN KEY (R_EMP)   REFERENCES Employees (E_ID),
  CONSTRAINT ck_r_pay    CHECK (R_PAY IN ('наличные','карта','СБП')),
  CONSTRAINT ck_r_status CHECK (R_STATUS IN ('оплачен','выдан','отменен'))
);

CREATE TABLE Receipt_items (
  RI_RECEIPT INT          NOT NULL,
  RI_ITEM    INT          NOT NULL,
  RI_QTY     INT          NOT NULL,
  RI_PRICE   DECIMAL(7,2) NOT NULL,
  PRIMARY KEY (RI_RECEIPT, RI_ITEM),
  CONSTRAINT fk_ri_receipt FOREIGN KEY (RI_RECEIPT) REFERENCES Receipts (R_ID),
  CONSTRAINT fk_ri_item    FOREIGN KEY (RI_ITEM)    REFERENCES Items (I_ID),
  CONSTRAINT ck_ri_qty   CHECK (RI_QTY > 0),
  CONSTRAINT ck_ri_price CHECK (RI_PRICE > 0)
);
"""

CITY_LOCAL = """
-- ===== Локальные таблицы города: не реплицируются =====
CREATE TABLE Stock (
  ST_POINT CHAR(3)  NOT NULL,
  ST_ITEM  INT      NOT NULL,
  ST_QTY   INT      NOT NULL,
  ST_DATE  DATETIME NOT NULL,
  PRIMARY KEY (ST_POINT, ST_ITEM),
  CONSTRAINT fk_st_point FOREIGN KEY (ST_POINT) REFERENCES Points (PT_ID),
  CONSTRAINT fk_st_item  FOREIGN KEY (ST_ITEM)  REFERENCES Items (I_ID),
  CONSTRAINT ck_st_qty CHECK (ST_QTY >= 0)
);

CREATE TABLE Bake_orders (
  O_ID      INT AUTO_INCREMENT PRIMARY KEY,
  O_POINT   CHAR(3)     NOT NULL,
  O_EMP     INT         NOT NULL,
  O_CREATED DATE        NOT NULL,
  O_WANTED  DATE        NOT NULL,
  O_STATUS  VARCHAR(12) NOT NULL DEFAULT 'создана',
  CONSTRAINT fk_o_point FOREIGN KEY (O_POINT) REFERENCES Points (PT_ID),
  CONSTRAINT fk_o_emp   FOREIGN KEY (O_EMP)   REFERENCES Employees (E_ID),
  CONSTRAINT ck_o_dates  CHECK (O_WANTED >= O_CREATED),
  CONSTRAINT ck_o_status CHECK (O_STATUS IN
    ('создана','отправлена','утверждена','отгружена','принята','отклонена'))
);

CREATE TABLE Order_items (
  OI_ORDER   INT NOT NULL,
  OI_ITEM    INT NOT NULL,
  OI_QTY     INT NOT NULL,
  OI_SHIPPED INT NOT NULL DEFAULT 0,
  PRIMARY KEY (OI_ORDER, OI_ITEM),
  CONSTRAINT fk_oi_order FOREIGN KEY (OI_ORDER) REFERENCES Bake_orders (O_ID),
  CONSTRAINT fk_oi_item  FOREIGN KEY (OI_ITEM)  REFERENCES Items (I_ID),
  CONSTRAINT ck_oi_qty CHECK (OI_QTY > 0),
  CONSTRAINT ck_oi_shp CHECK (OI_SHIPPED >= 0)
);
"""

def rights(city, mgr_point):
    return f"""
-- ===== Права через представления и GRANT (не триггеры) =====
-- Управляющий видит и меняет только заявки СВОЕЙ кофейни в статусе 'создана'
CREATE VIEW v_my_orders AS
  SELECT * FROM Bake_orders
  WHERE O_STATUS = 'создана'
    AND O_POINT = (SELECT E_POINT FROM Employees
                   WHERE E_LOGIN = SUBSTRING_INDEX(USER(), '@', 1))
WITH CHECK OPTION;

-- Цех города видит только отправленные и утвержденные заявки
CREATE VIEW v_city_orders AS
  SELECT * FROM Bake_orders
  WHERE O_STATUS IN ('отправлена', 'утверждена')
WITH CHECK OPTION;

-- Смена статуса - только процедурами
DELIMITER //
CREATE PROCEDURE send_order(IN p_id INT)
SQL SECURITY DEFINER
BEGIN
  UPDATE Bake_orders
     SET O_STATUS = 'отправлена'
   WHERE O_ID = p_id
     AND O_STATUS = 'создана'
     AND O_POINT = (SELECT E_POINT FROM Employees
                    WHERE E_LOGIN = SUBSTRING_INDEX(USER(), '@', 1));
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Заявка не найдена или недоступна';
  END IF;
END//

CREATE PROCEDURE approve_order(IN p_id INT)
SQL SECURITY DEFINER
BEGIN
  UPDATE Bake_orders SET O_STATUS = 'утверждена'
   WHERE O_ID = p_id AND O_STATUS = 'отправлена';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Заявка не найдена или недоступна';
  END IF;
END//
DELIMITER ;

CREATE USER '{mgr_point.lower()}_manager'@'%' IDENTIFIED BY 'password';
GRANT SELECT, INSERT, UPDATE, DELETE ON coffee.v_my_orders TO '{mgr_point.lower()}_manager'@'%';
GRANT EXECUTE ON PROCEDURE coffee.send_order TO '{mgr_point.lower()}_manager'@'%';

CREATE USER '{city}_cook'@'%' IDENTIFIED BY 'password';
GRANT SELECT ON coffee.v_city_orders TO '{city}_cook'@'%';
GRANT EXECUTE ON PROCEDURE coffee.approve_order TO '{city}_cook'@'%';
"""

HEAD = """-- Выполняется один раз при первом запуске контейнера.
-- SQL_LOG_BIN = 0: создание схемы не пишется в журнал и не реплицируется,
-- каждый узел создает свою схему сам.
SET SESSION SQL_LOG_BIN = 0;
CREATE DATABASE coffee CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE coffee;

-- Пользователь для репликации
CREATE USER repl@'%' IDENTIFIED WITH mysql_native_password BY 'password';
GRANT REPLICATION SLAVE ON *.* TO repl@'%';
"""

w("init/center/01_schema.sql", "-- УЗЕЛ: ЦЕНТР (головной офис)\n" + HEAD + """
-- Пользователь для FEDERATED-доступа к узлам городов
CREATE USER fed@'%' IDENTIFIED WITH mysql_native_password BY 'password';
""" + NSI + RECEIPTS)
for city, cname, mgr in (("msk", "МОСКВА", "M01"), ("kzn", "КАЗАНЬ", "K01")):
    w(f"init/{city}/01_schema.sql", f"-- УЗЕЛ: {cname}\n" + HEAD + """
-- Пользователь для распределенного запроса из центра (только чтение остатков)
CREATE USER fed@'%' IDENTIFIED WITH mysql_native_password BY 'password';
GRANT SELECT ON coffee.* TO fed@'%';
""" + NSI + RECEIPTS + CITY_LOCAL + rights(city, mgr))

# ---------------------------------------------------------------- данные
def q(v):
    if v is None:
        return "NULL"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"

def ins(table, rows):
    vals = ",\n".join("  (" + ", ".join(q(x) for x in r) + ")" for r in rows)
    return f"INSERT INTO {table} VALUES\n{vals};\n\n"

cities = [("MSK", "Москва"), ("KZN", "Казань")]
points = [
    ("M01", "MSK", "Зерна у дома - Арбат", "Москва, ул. Арбат, 12", "2024-03-01", None),
    ("M02", "MSK", "Зерна у дома - Таганка", "Москва, ул. Таганская, 5", "2024-09-15", None),
    ("K01", "KZN", "Зерна у дома - Баумана", "Казань, ул. Баумана, 41", "2025-02-10", None),
    ("K02", "KZN", "Зерна у дома - Кремлевская", "Казань, ул. Кремлевская, 18", "2025-06-01", None),
]
categories = [(1, "Кофе", "0"), (2, "Чай", "0"), (3, "Выпечка", "1")]
items = [
    (101, "Эспрессо", 1, 40, "мл", 140), (102, "Американо 0,3", 1, 300, "мл", 180),
    (103, "Капучино 0,3", 1, 300, "мл", 230), (104, "Капучино 0,4", 1, 400, "мл", 270),
    (105, "Латте 0,3", 1, 300, "мл", 240), (106, "Латте 0,4", 1, 400, "мл", 280),
    (107, "Флэт уайт", 1, 250, "мл", 260), (108, "Раф ванильный", 1, 300, "мл", 290),
    (201, "Чай черный", 2, 400, "мл", 160), (202, "Чай зеленый", 2, 400, "мл", 160),
    (203, "Улун молочный", 2, 400, "мл", 190), (204, "Облепиховый чай", 2, 400, "мл", 220),
    (205, "Матча латте", 2, 300, "мл", 290),
    (301, "Круассан классический", 3, 1, "шт", 150), (302, "Круассан миндальный", 3, 1, "шт", 210),
    (303, "Синнабон", 3, 1, "шт", 230), (304, "Маффин шоколадный", 3, 1, "шт", 170),
    (305, "Сырник запеченный", 3, 1, "шт", 160), (306, "Эчпочмак", 3, 1, "шт", 140),
    (307, "Чак-чак", 3, 1, "шт", 190), (308, "Пирог с вишней", 3, 1, "шт", 180),
    (309, "Брауни", 3, 1, "шт", 200), (310, "Кекс лимонный", 3, 1, "шт", 150),
]
items = [i + ("1",) for i in items]
posts = [
    ("Бариста", 65000, "2024-01-01", None), ("Управляющий", 95000, "2024-01-01", None),
    ("Пекарь", 70000, "2024-01-01", None), ("Менеджер центра", 120000, "2024-01-01", None),
    ("Специалист по кадрам", 90000, "2024-01-01", None),
]
lnames = ["Иванова", "Петров", "Сидорова", "Галиев", "Хабибуллина", "Смирнов", "Кузнецова", "Сафин",
          "Морозова", "Волков", "Зарипова", "Лебедев", "Ахметова", "Новиков", "Шарипов", "Федорова",
          "Гарипов", "Соколова", "Миннуллин", "Попова", "Валиев", "Орлова", "Нуриев", "Егорова"]
fnames = ["Анна", "Иван", "Мария", "Ильдар", "Алсу", "Дмитрий", "Ольга", "Рамиль", "Елена", "Артем",
          "Гульнара", "Сергей", "Дина", "Павел", "Тимур", "Ксения", "Айдар", "Юлия", "Марат", "Наталья",
          "Руслан", "Екатерина", "Азат", "Светлана"]
emps, eid = [], 1
def emp(post, point, city, login=None):
    global eid
    emps.append((eid, lnames[eid - 1], fnames[eid - 1], post, point, city,
                 f"2025-0{random.randint(1, 9)}-{random.randint(10, 28)}", login))
    eid += 1
    return eid - 1
emp("Менеджер центра", None, "MSK", "center_manager")
emp("Специалист по кадрам", None, "MSK", "center_hr")
baristas, managers = {}, {}
for pt, city in (("M01", "MSK"), ("M02", "MSK"), ("K01", "KZN"), ("K02", "KZN")):
    managers[pt] = emp("Управляющий", pt, city, f"{pt.lower()}_manager")
    baristas[pt] = [emp("Бариста", pt, city, f"{pt.lower()}_barista{k}") for k in (1, 2, 3)]
for city in ("MSK", "KZN"):
    emp("Пекарь", None, city, f"{city.lower()}_cook")
    emp("Пекарь", None, city, None)

nsi = "-- ДАННЫЕ НСИ. Выполняется ТОЛЬКО на центре -> реплицируется в Москву и Казань (РОК)\nUSE coffee;\n\n"
nsi += ins("Cities", cities) + ins("Points", points) + ins("Categories", categories)
nsi += ins("Items", items) + ins("Posts", posts) + ins("Employees", emps)
w("data/center_nsi.sql", nsi)

price = {i[0]: i[5] for i in items}
bakery = [i[0] for i in items if i[2] == 3]
for city, pts in (("msk", ("M01", "M02")), ("kzn", ("K01", "K02"))):
    off = 2 if city == "msk" else 3
    out = f"-- ДАННЫЕ ГОРОДА ({city.upper()}). Выполняется на узле города.\n"
    out += "-- Чеки автоматически консолидируются в центр (РКД), остатки и заявки остаются в городе.\nUSE coffee;\n\n"
    # чеки: явные ID по правилу чередования (offset узла, шаг 3)
    rec, ri, rid = [], [], off
    for n in range(40):
        pt = pts[n % 2]
        day = datetime.date(2026, 12, 14 + n // 14)
        dt = f"{day} {random.randint(8, 20):02d}:{random.randint(0, 59):02d}:00"
        rec.append((rid, pt, random.choice(baristas[pt]), dt, random.choice(["карта", "карта", "СБП", "наличные"]), "выдан"))
        for it in random.sample([i[0] for i in items], random.randint(1, 3)):
            ri.append((rid, it, random.randint(1, 2), price[it]))
        rid += 3
    out += "-- 40 чеков: номера идут с шагом 3 (auto_increment_increment = 3, offset = %d)\n" % off
    out += ins("Receipts (R_ID, R_POINT, R_EMP, R_DT, R_PAY, R_STATUS)", rec)
    out += ins("Receipt_items", ri)
    st = [(pt, it, random.randint(0, 25), "2026-12-17 08:00:00") for pt in pts for it in bakery]
    out += "-- Остатки выпечки (учет только для категории с C_STOCK = '1')\n" + ins("Stock", st)
    ords, oitems, oid = [], [], off
    statuses = ["принята"] * 4 + ["отгружена", "утверждена", "отправлена", "создана", "создана", "создана"]
    for n, s in enumerate(statuses):
        pt = pts[n % 2]
        d = datetime.date(2026, 12, 8 + n)
        ords.append((oid, pt, managers[pt], str(d), str(d + datetime.timedelta(days=1)), s))
        for it in random.sample(bakery, random.randint(2, 4)):
            qn = random.randint(10, 30)
            oitems.append((oid, it, qn, qn if s in ("принята", "отгружена") else 0))
        oid += 3
    out += ins("Bake_orders", ords) + ins("Order_items", oitems)
    w(f"data/{city}.sql", out)
print("ok", len(emps), "employees")
