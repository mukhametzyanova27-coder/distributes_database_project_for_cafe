-- Автор: Мухаметзянова Дильбар, группа БАСБ252
SET NAMES utf8mb4;
-- УЗЕЛ: ЦЕНТР (головной офис)
-- Выполняется один раз при первом запуске контейнера.
-- SQL_LOG_BIN = 0: создание схемы не пишется в журнал и не реплицируется,
-- каждый узел создает свою схему сам.
SET SESSION SQL_LOG_BIN = 0;
CREATE DATABASE coffee CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE coffee;

-- Пользователь для репликации
CREATE USER repl@'%' IDENTIFIED WITH mysql_native_password BY 'password';
GRANT REPLICATION SLAVE ON *.* TO repl@'%';

-- Пользователь для FEDERATED-доступа к узлам городов
CREATE USER fed@'%' IDENTIFIED WITH mysql_native_password BY 'password';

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

-- Очистка двоичного журнала: репликация начнется с пустого журнала,
-- в нее попадут только данные, загруженные после настройки.
RESET MASTER;
