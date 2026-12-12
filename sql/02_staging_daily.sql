-- Выполняйте файл целиком в одном сеансе Trino. День задаётся в EXECUTE ниже.
CREATE SCHEMA IF NOT EXISTS postgresql.stg;

-- ============ СПРАВОЧНИКИ ============
-- Регионы: 5 строк
DROP TABLE IF EXISTS postgresql.stg.region;
CREATE TABLE postgresql.stg.region AS
SELECT * FROM tpch.tiny.region;

-- Страны: 25 строк
DROP TABLE IF EXISTS postgresql.stg.nation;
CREATE TABLE postgresql.stg.nation AS
SELECT * FROM tpch.tiny.nation;

-- Клиенты: 1 500 строк
DROP TABLE IF EXISTS postgresql.stg.customer;
CREATE TABLE postgresql.stg.customer AS
SELECT * FROM tpch.tiny.customer;

-- Поставщики: 100 строк
DROP TABLE IF EXISTS postgresql.stg.supplier;
CREATE TABLE postgresql.stg.supplier AS
SELECT * FROM tpch.tiny.supplier;

-- Товары: 2 000 строк
DROP TABLE IF EXISTS postgresql.stg.part;
CREATE TABLE postgresql.stg.part AS
SELECT * FROM tpch.tiny.part;

-- Товары у поставщиков: 8 000 строк
DROP TABLE IF EXISTS postgresql.stg.partsupp;
CREATE TABLE postgresql.stg.partsupp AS
SELECT * FROM tpch.tiny.partsupp;

DROP TABLE IF EXISTS postgresql.stg.orders;
CREATE TABLE postgresql.stg.orders AS
SELECT * FROM tpch.tiny.orders WITH NO DATA;

PREPARE load_daily_orders FROM
INSERT INTO postgresql.stg.orders
SELECT *
FROM tpch.tiny.orders
WHERE orderdate = ?;

EXECUTE load_daily_orders USING DATE '1995-03-15';
DEALLOCATE PREPARE load_daily_orders;

-- Берём все позиции отобранных заказов, независимо от даты отгрузки.
DROP TABLE IF EXISTS postgresql.stg.lineitem;
CREATE TABLE postgresql.stg.lineitem AS
SELECT l.*
FROM tpch.tiny.lineitem l
JOIN postgresql.stg.orders o ON o.orderkey = l.orderkey;
