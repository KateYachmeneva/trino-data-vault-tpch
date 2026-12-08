-- Этап 4. Staging: копия источника tpch.tiny в PostgreSQL.
-- Выполняется в Trino после 01_ddl.sql.
--
-- Зачем: dds загружается из этой копии, а не напрямую из источника.
-- Данные копируются как есть: без хешей, переименований и смены типов.
-- Все преобразования делает следующий шаг, загрузка в dds.
--
-- Скрипт можно запускать повторно: DROP удаляет старую копию,
-- CREATE TABLE AS SELECT создаёт таблицу и сразу заполняет её.
-- Историю staging не хранит, она накапливается в dds.

CREATE SCHEMA IF NOT EXISTS postgresql.stg;

-- ============ СПРАВОЧНИКИ ============
-- Дат в них нет, поэтому и при загрузке за день они берутся целиком.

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

-- ============ ЗАКАЗЫ ============
-- День заказа определяет orders.orderdate. В lineitem даты заказа нет,
-- позиции за день находятся через соединение с orders по orderkey.

-- Заказы: 15 000 строк
DROP TABLE IF EXISTS postgresql.stg.orders;
CREATE TABLE postgresql.stg.orders AS
SELECT * FROM tpch.tiny.orders;

-- Позиции заказов: 60 175 строк
DROP TABLE IF EXISTS postgresql.stg.lineitem;
CREATE TABLE postgresql.stg.lineitem AS
SELECT * FROM tpch.tiny.lineitem;

-- ============ ПРОВЕРКА ============
-- В каждой строке source_rows и stg_rows должны совпасть.

SELECT 'region' AS table_name,
       (SELECT count(*) FROM tpch.tiny.region) AS source_rows,
       (SELECT count(*) FROM postgresql.stg.region) AS stg_rows
UNION ALL
SELECT 'nation', (SELECT count(*) FROM tpch.tiny.nation), (SELECT count(*) FROM postgresql.stg.nation)
UNION ALL
SELECT 'customer', (SELECT count(*) FROM tpch.tiny.customer), (SELECT count(*) FROM postgresql.stg.customer)
UNION ALL
SELECT 'supplier', (SELECT count(*) FROM tpch.tiny.supplier), (SELECT count(*) FROM postgresql.stg.supplier)
UNION ALL
SELECT 'part', (SELECT count(*) FROM tpch.tiny.part), (SELECT count(*) FROM postgresql.stg.part)
UNION ALL
SELECT 'partsupp', (SELECT count(*) FROM tpch.tiny.partsupp), (SELECT count(*) FROM postgresql.stg.partsupp)
UNION ALL
SELECT 'orders', (SELECT count(*) FROM tpch.tiny.orders), (SELECT count(*) FROM postgresql.stg.orders)
UNION ALL
SELECT 'lineitem', (SELECT count(*) FROM tpch.tiny.lineitem), (SELECT count(*) FROM postgresql.stg.lineitem)
;
