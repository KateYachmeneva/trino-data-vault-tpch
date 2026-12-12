-- Ячменева Екатерина. Итоговое домашнее задание. Слой DDS Data Vault в Trino.
-- Выполните файл целиком в одном подключении Trino. Нужны каталоги tpch и postgresql.
-- Режим задаётся в единственной строке EXECUTE load_orders USING ниже.
-- CAST(NULL AS date) загружает весь период. Для загрузки одного дня
-- замените CAST(NULL AS date) в строке EXECUTE на DATE '1995-03-15'.
-- Каждый запуск обновляет staging и добавляет в DDS новые ключи и версии.

CREATE SCHEMA IF NOT EXISTS postgresql.dds;

-- ============ ХАБЫ ============

-- Ключ: hk_customer
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_customer (
    hk_customer   varchar(32)  NOT NULL,  -- хеш от custkey
    custkey       bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- Ключ: hk_nation
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_nation (
    hk_nation   varchar(32)  NOT NULL,  -- хеш от nationkey
    nationkey       bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- Ключ: hk_region
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_region (
    hk_region     varchar(32)  NOT NULL,  -- хеш от regionkey
    regionkey     bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- Ключ: hk_supplier
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_supplier (
    hk_supplier   varchar(32)  NOT NULL,  -- хеш от suppkey
    suppkey       bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- Ключ: hk_part
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_part (
    hk_part       varchar(32)  NOT NULL,  -- хеш от partkey
    partkey       bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- Ключ: hk_order
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_order (
    hk_order      varchar(32)  NOT NULL,  -- хеш от orderkey
    orderkey      bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- ============ ЛИНКИ ============

-- Ключ: hk_customer_nation
CREATE TABLE IF NOT EXISTS postgresql.dds.link_customer_nation (
    hk_customer_nation varchar(32)  NOT NULL,  -- хеш от custkey + nationkey
    hk_customer        varchar(32)  NOT NULL,  -- ссылка на hub_customer
    hk_nation          varchar(32)  NOT NULL,  -- ссылка на hub_nation
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- Ключ: hk_nation_region
CREATE TABLE IF NOT EXISTS postgresql.dds.link_nation_region (
    hk_nation_region varchar(32)  NOT NULL,  -- хеш от nationkey + regionkey
    hk_nation          varchar(32)  NOT NULL,  -- ссылка на hub_nation
    hk_region          varchar(32)  NOT NULL,  -- ссылка на hub_region
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- Ключ: hk_supplier_nation
CREATE TABLE IF NOT EXISTS postgresql.dds.link_supplier_nation (
    hk_supplier_nation varchar(32)  NOT NULL,  -- хеш от suppkey + nationkey
    hk_supplier        varchar(32)  NOT NULL,  -- ссылка на hub_supplier
    hk_nation          varchar(32)  NOT NULL,  -- ссылка на hub_nation
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- Ключ: hk_order_customer
CREATE TABLE IF NOT EXISTS postgresql.dds.link_order_customer (
    hk_order_customer  varchar(32)  NOT NULL,  -- хеш от orderkey + custkey
    hk_order           varchar(32)  NOT NULL,  -- ссылка на hub_order
    hk_customer        varchar(32)  NOT NULL,  -- ссылка на hub_customer
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- Ключ: hk_part_supplier
CREATE TABLE IF NOT EXISTS postgresql.dds.link_part_supplier (
    hk_part_supplier   varchar(32)  NOT NULL,  -- хеш от partkey + suppkey
    hk_part            varchar(32)  NOT NULL,  -- ссылка на hub_part
    hk_supplier        varchar(32)  NOT NULL,  -- ссылка на hub_supplier
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- Ключ: hk_lineitem
CREATE TABLE IF NOT EXISTS postgresql.dds.link_lineitem (
    hk_lineitem        varchar(32)  NOT NULL,  -- хеш от orderkey + partkey + suppkey + linenumber
    hk_order           varchar(32)  NOT NULL,  -- ссылка на hub_order
    hk_part            varchar(32)  NOT NULL,  -- ссылка на hub_part
    hk_supplier        varchar(32)  NOT NULL,  -- ссылка на hub_supplier
    linenumber         integer      NOT NULL,  -- зависимый ключ: номер строки в заказе
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- ============ САТЕЛЛИТЫ ============

-- Ключ: hk_customer + load_date (у одного клиента может быть много версий)
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_customer (
    hk_customer   varchar(32)  NOT NULL,  -- ссылка на hub_customer
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    name          varchar(25),
    address       varchar(40),
    phone         varchar(15),
    acctbal       decimal(15, 2),
    mktsegment    varchar(10),
    comment       varchar(117)
);

-- Ключ: hk_region + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_region (
    hk_region     varchar(32)  NOT NULL,  -- ссылка на hub_region
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    name          varchar(25),
    comment       varchar(152)
);

-- Ключ: hk_nation + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_nation (
    hk_nation     varchar(32)  NOT NULL,  -- ссылка на hub_nation
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    name          varchar(25),
    comment       varchar(152)
);

-- Ключ: hk_supplier + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_supplier (
    hk_supplier   varchar(32)  NOT NULL,  -- ссылка на hub_supplier
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    name          varchar(25),
    address       varchar(40),
    phone         varchar(15),
    acctbal       decimal(15, 2),
    comment       varchar(101)
);

-- Ключ: hk_part + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_part (
    hk_part       varchar(32)  NOT NULL,  -- ссылка на hub_part
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    name          varchar(55),
    mfgr          varchar(25),
    brand         varchar(10),
    type          varchar(25),
    size          integer,
    container     varchar(10),
    retailprice   decimal(15, 2),
    comment       varchar(23)
);

-- Ключ: hk_order + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_order (
    hk_order      varchar(32)  NOT NULL,  -- ссылка на hub_order
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    orderstatus   varchar(1),
    totalprice    decimal(15, 2),
    orderdate     date,
    orderpriority varchar(15),
    clerk         varchar(15),
    shippriority  integer,
    comment       varchar(79)
);

-- Ключ: hk_part_supplier + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_part_supplier (
    hk_part_supplier varchar(32)  NOT NULL,  -- ссылка на link_part_supplier
    load_date        timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff         varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source    varchar(50)  NOT NULL,
    availqty         integer,
    supplycost       decimal(15, 2),
    comment          varchar(199)
);

-- Ключ: hk_lineitem + load_date
CREATE TABLE IF NOT EXISTS postgresql.dds.sat_lineitem (
    hk_lineitem   varchar(32)  NOT NULL,  -- ссылка на link_lineitem
    load_date     timestamp(6) NOT NULL,  -- когда загружена эта версия
    hashdiff      varchar(32)  NOT NULL,  -- хеш от всех описательных колонок
    record_source varchar(50)  NOT NULL,
    quantity      decimal(15, 2),
    extendedprice decimal(15, 2),
    discount      decimal(15, 2),
    tax           decimal(15, 2),
    returnflag    varchar(1),
    linestatus    varchar(1),
    shipdate      date,
    commitdate    date,
    receiptdate   date,
    shipinstruct  varchar(25),
    shipmode      varchar(10),
    comment       varchar(44)
);

-- ============ STAGING ============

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

PREPARE load_orders FROM
INSERT INTO postgresql.stg.orders
WITH params (load_day) AS (VALUES (CAST(? AS date)))
SELECT o.*
FROM tpch.tiny.orders o
CROSS JOIN params p
WHERE p.load_day IS NULL OR o.orderdate = p.load_day;

EXECUTE load_orders USING CAST(NULL AS date);
DEALLOCATE PREPARE load_orders;

-- Берём все позиции отобранных заказов, независимо от даты отгрузки.
DROP TABLE IF EXISTS postgresql.stg.lineitem;
CREATE TABLE postgresql.stg.lineitem AS
SELECT l.*
FROM tpch.tiny.lineitem l
JOIN postgresql.stg.orders o ON o.orderkey = l.orderkey;

-- ============ ЗАГРУЗКА DDS ============

-- Хеш-ключ: to_hex(md5(to_utf8(текст)))
--   CAST(... AS varchar) - число в текст
--   to_utf8              - текст в байты, md5 работает только с ними
--   md5                  - хеш, 16 байт
--   to_hex               - байты в 32 символа
-- Части составного ключа соединяем через '|', иначе 1 + 23 и 12 + 3
-- дали бы одинаковый текст 123 и одинаковый хеш.

-- ============ ХАБЫ ============

INSERT INTO postgresql.dds.hub_customer (hk_customer, custkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.custkey AS varchar)))),
    s.custkey,
    localtimestamp(6),
    'tpch.tiny.customer'
FROM postgresql.stg.customer s
WHERE NOT EXISTS (                      -- такого клиента в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_customer h
    WHERE h.custkey = s.custkey
);

INSERT INTO postgresql.dds.hub_region (hk_region, regionkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.regionkey AS varchar)))),
    s.regionkey,
    localtimestamp(6),
    'tpch.tiny.region'
FROM postgresql.stg.region s
WHERE NOT EXISTS (                      -- такого региона в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_region h
    WHERE h.regionkey = s.regionkey
);

INSERT INTO postgresql.dds.hub_nation (hk_nation, nationkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.nationkey AS varchar)))),
    s.nationkey,
    localtimestamp(6),
    'tpch.tiny.nation'
FROM postgresql.stg.nation s
WHERE NOT EXISTS (                      -- такой страны в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_nation h
    WHERE h.nationkey = s.nationkey
);

INSERT INTO postgresql.dds.hub_supplier (hk_supplier, suppkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.suppkey AS varchar)))),
    s.suppkey,
    localtimestamp(6),
    'tpch.tiny.supplier'
FROM postgresql.stg.supplier s
WHERE NOT EXISTS (                      -- такого поставщика в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_supplier h
    WHERE h.suppkey = s.suppkey
);

INSERT INTO postgresql.dds.hub_part (hk_part, partkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.partkey AS varchar)))),
    s.partkey,
    localtimestamp(6),
    'tpch.tiny.part'
FROM postgresql.stg.part s
WHERE NOT EXISTS (                      -- такого товара в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_part h
    WHERE h.partkey = s.partkey
);

INSERT INTO postgresql.dds.hub_order (hk_order, orderkey, load_date, record_source)
SELECT
    to_hex(md5(to_utf8(CAST(s.orderkey AS varchar)))),
    s.orderkey,
    localtimestamp(6),
    'tpch.tiny.orders'
FROM postgresql.stg.orders s
WHERE NOT EXISTS (                      -- такого заказа в хабе ещё нет
    SELECT 1
    FROM postgresql.dds.hub_order h
    WHERE h.orderkey = s.orderkey
);

-- ============ ЛИНКИ ============

INSERT INTO postgresql.dds.link_customer_nation
    (hk_customer_nation, hk_customer, hk_nation, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(custkey AS varchar) || '|' || CAST(nationkey AS varchar)))) AS hk_customer_nation,
        to_hex(md5(to_utf8(CAST(custkey AS varchar)))) AS hk_customer,    -- тот же хеш, что в hub_customer
        to_hex(md5(to_utf8(CAST(nationkey AS varchar)))) AS hk_nation     -- тот же хеш, что в hub_nation
    FROM postgresql.stg.customer
)
SELECT
    src.hk_customer_nation,
    src.hk_customer,
    src.hk_nation,
    localtimestamp(6),
    'tpch.tiny.customer'
FROM src
WHERE NOT EXISTS (                      -- такой связи в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_customer_nation l
    WHERE l.hk_customer_nation = src.hk_customer_nation
);

INSERT INTO postgresql.dds.link_nation_region
    (hk_nation_region, hk_nation, hk_region, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(nationkey AS varchar) || '|' || CAST(regionkey AS varchar)))) AS hk_nation_region,
        to_hex(md5(to_utf8(CAST(nationkey AS varchar)))) AS hk_nation,    -- тот же хеш, что в hub_nation
        to_hex(md5(to_utf8(CAST(regionkey AS varchar)))) AS hk_region     -- тот же хеш, что в hub_region
    FROM postgresql.stg.nation
)
SELECT
    src.hk_nation_region,
    src.hk_nation,
    src.hk_region,
    localtimestamp(6),
    'tpch.tiny.nation'
FROM src
WHERE NOT EXISTS (                      -- такой связи в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_nation_region l
    WHERE l.hk_nation_region = src.hk_nation_region
);

INSERT INTO postgresql.dds.link_supplier_nation
    (hk_supplier_nation, hk_supplier, hk_nation, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(suppkey AS varchar) || '|' || CAST(nationkey AS varchar)))) AS hk_supplier_nation,
        to_hex(md5(to_utf8(CAST(suppkey AS varchar)))) AS hk_supplier,    -- тот же хеш, что в hub_supplier
        to_hex(md5(to_utf8(CAST(nationkey AS varchar)))) AS hk_nation     -- тот же хеш, что в hub_nation
    FROM postgresql.stg.supplier
)
SELECT
    src.hk_supplier_nation,
    src.hk_supplier,
    src.hk_nation,
    localtimestamp(6),
    'tpch.tiny.supplier'
FROM src
WHERE NOT EXISTS (                      -- такой связи в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_supplier_nation l
    WHERE l.hk_supplier_nation = src.hk_supplier_nation
);

INSERT INTO postgresql.dds.link_order_customer
    (hk_order_customer, hk_order, hk_customer, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(orderkey AS varchar) || '|' || CAST(custkey AS varchar)))) AS hk_order_customer,
        to_hex(md5(to_utf8(CAST(orderkey AS varchar)))) AS hk_order,      -- тот же хеш, что в hub_order
        to_hex(md5(to_utf8(CAST(custkey AS varchar)))) AS hk_customer     -- тот же хеш, что в hub_customer
    FROM postgresql.stg.orders
)
SELECT
    src.hk_order_customer,
    src.hk_order,
    src.hk_customer,
    localtimestamp(6),
    'tpch.tiny.orders'
FROM src
WHERE NOT EXISTS (                      -- такой связи в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_order_customer l
    WHERE l.hk_order_customer = src.hk_order_customer
);

-- partsupp: у таблицы нет своего хаба, её ключ - пара товар + поставщик.
INSERT INTO postgresql.dds.link_part_supplier
    (hk_part_supplier, hk_part, hk_supplier, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(partkey AS varchar) || '|' || CAST(suppkey AS varchar)))) AS hk_part_supplier,
        to_hex(md5(to_utf8(CAST(partkey AS varchar)))) AS hk_part,        -- тот же хеш, что в hub_part
        to_hex(md5(to_utf8(CAST(suppkey AS varchar)))) AS hk_supplier     -- тот же хеш, что в hub_supplier
    FROM postgresql.stg.partsupp
)
SELECT
    src.hk_part_supplier,
    src.hk_part,
    src.hk_supplier,
    localtimestamp(6),
    'tpch.tiny.partsupp'
FROM src
WHERE NOT EXISTS (                      -- такой связи в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_part_supplier l
    WHERE l.hk_part_supplier = src.hk_part_supplier
);

-- lineitem: ключ из трёх хабов и зависимого ключа linenumber.
-- Без linenumber две позиции заказа с одним товаром и поставщиком
-- получили бы одинаковый хеш.
INSERT INTO postgresql.dds.link_lineitem
    (hk_lineitem, hk_order, hk_part, hk_supplier, linenumber, load_date, record_source)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(
            CAST(orderkey AS varchar) || '|' || CAST(partkey AS varchar) || '|' ||
            CAST(suppkey AS varchar) || '|' || CAST(linenumber AS varchar)
        ))) AS hk_lineitem,
        to_hex(md5(to_utf8(CAST(orderkey AS varchar)))) AS hk_order,      -- тот же хеш, что в hub_order
        to_hex(md5(to_utf8(CAST(partkey AS varchar)))) AS hk_part,        -- тот же хеш, что в hub_part
        to_hex(md5(to_utf8(CAST(suppkey AS varchar)))) AS hk_supplier,    -- тот же хеш, что в hub_supplier
        linenumber
    FROM postgresql.stg.lineitem
)
SELECT
    src.hk_lineitem,
    src.hk_order,
    src.hk_part,
    src.hk_supplier,
    src.linenumber,
    localtimestamp(6),
    'tpch.tiny.lineitem'
FROM src
WHERE NOT EXISTS (                      -- такой позиции в линке ещё нет
    SELECT 1
    FROM postgresql.dds.link_lineitem l
    WHERE l.hk_lineitem = src.hk_lineitem
);

-- ============ САТЕЛЛИТЫ ============

INSERT INTO postgresql.dds.sat_customer
    (hk_customer, load_date, hashdiff, record_source,
     name, address, phone, acctbal, mktsegment, comment)
WITH typed AS (                         -- 1. приводим типы: в источнике acctbal double
    SELECT
        custkey, name, address, phone,
        CAST(acctbal AS decimal(15, 2)) AS acctbal,
        mktsegment, comment
    FROM postgresql.stg.customer
),
src AS (                                -- 2. считаем хеш-ключ и hashdiff
    SELECT
        to_hex(md5(to_utf8(CAST(custkey AS varchar)))) AS hk_customer,
        to_hex(md5(to_utf8(
            coalesce(name, '')
            || '|' || coalesce(address, '')
            || '|' || coalesce(phone, '')
            || '|' || coalesce(CAST(acctbal AS varchar), '')
            || '|' || coalesce(mktsegment, '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,                -- coalesce: без него один NULL обнулил бы весь текст
        name, address, phone, acctbal, mktsegment, comment
    FROM typed
),
latest AS (                             -- 3. последняя сохранённая версия каждого клиента
    SELECT hk_customer, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_customer
    GROUP BY hk_customer
)
SELECT
    src.hk_customer,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.customer',
    src.name, src.address, src.phone, src.acctbal, src.mktsegment, src.comment
FROM src
LEFT JOIN latest ON latest.hk_customer = src.hk_customer
WHERE latest.hk_customer IS NULL        -- клиента ещё не было
   OR latest.hashdiff <> src.hashdiff;  -- или его описание изменилось

-- region:
INSERT INTO postgresql.dds.sat_region
    (hk_region, load_date, hashdiff, record_source,
     name, comment)
WITH src AS (                           -- 1. считаем хеш-ключ и hashdiff
    SELECT
        to_hex(md5(to_utf8(CAST(regionkey AS varchar)))) AS hk_region,
        to_hex(md5(to_utf8(
            coalesce(name, '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        name, comment
    FROM postgresql.stg.region
),
latest AS (                             -- 2. последняя сохранённая версия каждого региона
    SELECT hk_region, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_region
    GROUP BY hk_region
)
SELECT
    src.hk_region,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.region',
    src.name, src.comment
FROM src
LEFT JOIN latest ON latest.hk_region = src.hk_region
WHERE latest.hk_region IS NULL          -- региона ещё не было
   OR latest.hashdiff <> src.hashdiff;  -- или его описание изменилось

-- nation: regionkey не описание, а связь, она хранится в link_nation_region.
INSERT INTO postgresql.dds.sat_nation
    (hk_nation, load_date, hashdiff, record_source,
     name, comment)
WITH src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(nationkey AS varchar)))) AS hk_nation,
        to_hex(md5(to_utf8(
            coalesce(name, '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        name, comment
    FROM postgresql.stg.nation
),
latest AS (
    SELECT hk_nation, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_nation
    GROUP BY hk_nation
)
SELECT
    src.hk_nation,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.nation',
    src.name, src.comment
FROM src
LEFT JOIN latest ON latest.hk_nation = src.hk_nation
WHERE latest.hk_nation IS NULL
   OR latest.hashdiff <> src.hashdiff;

INSERT INTO postgresql.dds.sat_supplier
    (hk_supplier, load_date, hashdiff, record_source,
     name, address, phone, acctbal, comment)
WITH typed AS (                         -- в источнике acctbal double
    SELECT
        suppkey, name, address, phone,
        CAST(acctbal AS decimal(15, 2)) AS acctbal,
        comment
    FROM postgresql.stg.supplier
),
src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(suppkey AS varchar)))) AS hk_supplier,
        to_hex(md5(to_utf8(
            coalesce(name, '')
            || '|' || coalesce(address, '')
            || '|' || coalesce(phone, '')
            || '|' || coalesce(CAST(acctbal AS varchar), '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        name, address, phone, acctbal, comment
    FROM typed
),
latest AS (
    SELECT hk_supplier, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_supplier
    GROUP BY hk_supplier
)
SELECT
    src.hk_supplier,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.supplier',
    src.name, src.address, src.phone, src.acctbal, src.comment
FROM src
LEFT JOIN latest ON latest.hk_supplier = src.hk_supplier
WHERE latest.hk_supplier IS NULL
   OR latest.hashdiff <> src.hashdiff;

INSERT INTO postgresql.dds.sat_part
    (hk_part, load_date, hashdiff, record_source,
     name, mfgr, brand, type, size, container, retailprice, comment)
WITH typed AS (                         -- в источнике retailprice double
    SELECT
        partkey, name, mfgr, brand, type, size, container,
        CAST(retailprice AS decimal(15, 2)) AS retailprice,
        comment
    FROM postgresql.stg.part
),
src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(partkey AS varchar)))) AS hk_part,
        to_hex(md5(to_utf8(
            coalesce(name, '')
            || '|' || coalesce(mfgr, '')
            || '|' || coalesce(brand, '')
            || '|' || coalesce(type, '')
            || '|' || coalesce(CAST(size AS varchar), '')
            || '|' || coalesce(container, '')
            || '|' || coalesce(CAST(retailprice AS varchar), '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        name, mfgr, brand, type, size, container, retailprice, comment
    FROM typed
),
latest AS (
    SELECT hk_part, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_part
    GROUP BY hk_part
)
SELECT
    src.hk_part,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.part',
    src.name, src.mfgr, src.brand, src.type, src.size, src.container, src.retailprice, src.comment
FROM src
LEFT JOIN latest ON latest.hk_part = src.hk_part
WHERE latest.hk_part IS NULL
   OR latest.hashdiff <> src.hashdiff;

-- orders: custkey не описание, а связь, она хранится в link_order_customer.
INSERT INTO postgresql.dds.sat_order
    (hk_order, load_date, hashdiff, record_source,
     orderstatus, totalprice, orderdate, orderpriority, clerk, shippriority, comment)
WITH typed AS (                         -- в источнике totalprice double
    SELECT
        orderkey, orderstatus,
        CAST(totalprice AS decimal(15, 2)) AS totalprice,
        orderdate, orderpriority, clerk, shippriority, comment
    FROM postgresql.stg.orders
),
src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(orderkey AS varchar)))) AS hk_order,
        to_hex(md5(to_utf8(
            coalesce(orderstatus, '')
            || '|' || coalesce(CAST(totalprice AS varchar), '')
            || '|' || coalesce(CAST(orderdate AS varchar), '')
            || '|' || coalesce(orderpriority, '')
            || '|' || coalesce(clerk, '')
            || '|' || coalesce(CAST(shippriority AS varchar), '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        orderstatus, totalprice, orderdate, orderpriority, clerk, shippriority, comment
    FROM typed
),
latest AS (
    SELECT hk_order, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_order
    GROUP BY hk_order
)
SELECT
    src.hk_order,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.orders',
    src.orderstatus, src.totalprice, src.orderdate, src.orderpriority, src.clerk, src.shippriority, src.comment
FROM src
LEFT JOIN latest ON latest.hk_order = src.hk_order
WHERE latest.hk_order IS NULL
   OR latest.hashdiff <> src.hashdiff;

-- partsupp: сателлит линка, ключ тот же, что у link_part_supplier.
INSERT INTO postgresql.dds.sat_part_supplier
    (hk_part_supplier, load_date, hashdiff, record_source,
     availqty, supplycost, comment)
WITH typed AS (                         -- в источнике supplycost double
    SELECT
        partkey, suppkey, availqty,
        CAST(supplycost AS decimal(15, 2)) AS supplycost,
        comment
    FROM postgresql.stg.partsupp
),
src AS (
    SELECT
        to_hex(md5(to_utf8(CAST(partkey AS varchar) || '|' || CAST(suppkey AS varchar)))) AS hk_part_supplier,
        to_hex(md5(to_utf8(
            coalesce(CAST(availqty AS varchar), '')
            || '|' || coalesce(CAST(supplycost AS varchar), '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        availqty, supplycost, comment
    FROM typed
),
latest AS (
    SELECT hk_part_supplier, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_part_supplier
    GROUP BY hk_part_supplier
)
SELECT
    src.hk_part_supplier,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.partsupp',
    src.availqty, src.supplycost, src.comment
FROM src
LEFT JOIN latest ON latest.hk_part_supplier = src.hk_part_supplier
WHERE latest.hk_part_supplier IS NULL
   OR latest.hashdiff <> src.hashdiff;

-- lineitem: сателлит линка, ключ тот же, что у link_lineitem.
INSERT INTO postgresql.dds.sat_lineitem
    (hk_lineitem, load_date, hashdiff, record_source,
     quantity, extendedprice, discount, tax, returnflag, linestatus,
     shipdate, commitdate, receiptdate, shipinstruct, shipmode, comment)
WITH typed AS (                         -- в источнике суммы и количество double
    SELECT
        orderkey, partkey, suppkey, linenumber,
        CAST(quantity AS decimal(15, 2)) AS quantity,
        CAST(extendedprice AS decimal(15, 2)) AS extendedprice,
        CAST(discount AS decimal(15, 2)) AS discount,
        CAST(tax AS decimal(15, 2)) AS tax,
        returnflag, linestatus, shipdate, commitdate, receiptdate,
        shipinstruct, shipmode, comment
    FROM postgresql.stg.lineitem
),
src AS (
    SELECT
        to_hex(md5(to_utf8(
            CAST(orderkey AS varchar) || '|' || CAST(partkey AS varchar) || '|' ||
            CAST(suppkey AS varchar) || '|' || CAST(linenumber AS varchar)
        ))) AS hk_lineitem,
        to_hex(md5(to_utf8(
            coalesce(CAST(quantity AS varchar), '')
            || '|' || coalesce(CAST(extendedprice AS varchar), '')
            || '|' || coalesce(CAST(discount AS varchar), '')
            || '|' || coalesce(CAST(tax AS varchar), '')
            || '|' || coalesce(returnflag, '')
            || '|' || coalesce(linestatus, '')
            || '|' || coalesce(CAST(shipdate AS varchar), '')
            || '|' || coalesce(CAST(commitdate AS varchar), '')
            || '|' || coalesce(CAST(receiptdate AS varchar), '')
            || '|' || coalesce(shipinstruct, '')
            || '|' || coalesce(shipmode, '')
            || '|' || coalesce(comment, '')
        ))) AS hashdiff,
        quantity, extendedprice, discount, tax, returnflag, linestatus,
        shipdate, commitdate, receiptdate, shipinstruct, shipmode, comment
    FROM typed
),
latest AS (
    SELECT hk_lineitem, max_by(hashdiff, load_date) AS hashdiff
    FROM postgresql.dds.sat_lineitem
    GROUP BY hk_lineitem
)
SELECT
    src.hk_lineitem,
    localtimestamp(6),
    src.hashdiff,
    'tpch.tiny.lineitem',
    src.quantity, src.extendedprice, src.discount, src.tax, src.returnflag, src.linestatus,
    src.shipdate, src.commitdate, src.receiptdate, src.shipinstruct, src.shipmode, src.comment
FROM src
LEFT JOIN latest ON latest.hk_lineitem = src.hk_lineitem
WHERE latest.hk_lineitem IS NULL
   OR latest.hashdiff <> src.hashdiff;

-- ============ ПРОВЕРКИ ============

-- Запуск после 03_full_load.sql. Во всех трёх результатах ожидаются нули.

-- Строки линков, для которых отсутствует запись в соответствующем хабе.
SELECT 'link_customer_nation -> hub_customer' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_customer_nation p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_customer c WHERE c.hk_customer = p.hk_customer
)
UNION ALL
SELECT 'link_customer_nation -> hub_nation' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_customer_nation p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_nation c WHERE c.hk_nation = p.hk_nation
)
UNION ALL
SELECT 'link_nation_region -> hub_nation' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_nation_region p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_nation c WHERE c.hk_nation = p.hk_nation
)
UNION ALL
SELECT 'link_nation_region -> hub_region' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_nation_region p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_region c WHERE c.hk_region = p.hk_region
)
UNION ALL
SELECT 'link_supplier_nation -> hub_supplier' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_supplier_nation p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_supplier c WHERE c.hk_supplier = p.hk_supplier
)
UNION ALL
SELECT 'link_supplier_nation -> hub_nation' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_supplier_nation p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_nation c WHERE c.hk_nation = p.hk_nation
)
UNION ALL
SELECT 'link_order_customer -> hub_order' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_order_customer p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_order c WHERE c.hk_order = p.hk_order
)
UNION ALL
SELECT 'link_order_customer -> hub_customer' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_order_customer p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_customer c WHERE c.hk_customer = p.hk_customer
)
UNION ALL
SELECT 'link_part_supplier -> hub_part' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_part_supplier p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_part c WHERE c.hk_part = p.hk_part
)
UNION ALL
SELECT 'link_part_supplier -> hub_supplier' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_part_supplier p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_supplier c WHERE c.hk_supplier = p.hk_supplier
)
UNION ALL
SELECT 'link_lineitem -> hub_order' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_lineitem p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_order c WHERE c.hk_order = p.hk_order
)
UNION ALL
SELECT 'link_lineitem -> hub_part' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_lineitem p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_part c WHERE c.hk_part = p.hk_part
)
UNION ALL
SELECT 'link_lineitem -> hub_supplier' AS relationship, count(*) AS orphan_rows
FROM postgresql.dds.link_lineitem p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.hub_supplier c WHERE c.hk_supplier = p.hk_supplier
)
ORDER BY 1;

-- В каждом хабе и бизнес-ключ, и хеш должны быть уникальны.
-- Разность показывает число лишних строк, включая точные дубли.
WITH hubs (hub_name, business_key, hash_key) AS (
    SELECT 'hub_customer', custkey, hk_customer FROM postgresql.dds.hub_customer
    UNION ALL
    SELECT 'hub_nation', nationkey, hk_nation FROM postgresql.dds.hub_nation
    UNION ALL
    SELECT 'hub_region', regionkey, hk_region FROM postgresql.dds.hub_region
    UNION ALL
    SELECT 'hub_supplier', suppkey, hk_supplier FROM postgresql.dds.hub_supplier
    UNION ALL
    SELECT 'hub_part', partkey, hk_part FROM postgresql.dds.hub_part
    UNION ALL
    SELECT 'hub_order', orderkey, hk_order FROM postgresql.dds.hub_order
)
SELECT hub_name,
       count(*) - count(DISTINCT business_key) AS duplicate_business_keys,
       count(*) - count(DISTINCT hash_key) AS duplicate_hash_keys
FROM hubs
GROUP BY hub_name
ORDER BY hub_name;

-- Родители без единой версии в предусмотренном моделью сателлите.
SELECT 'hub_customer -> sat_customer' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_customer p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_customer c WHERE c.hk_customer = p.hk_customer
)
UNION ALL
SELECT 'hub_nation -> sat_nation' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_nation p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_nation c WHERE c.hk_nation = p.hk_nation
)
UNION ALL
SELECT 'hub_region -> sat_region' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_region p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_region c WHERE c.hk_region = p.hk_region
)
UNION ALL
SELECT 'hub_supplier -> sat_supplier' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_supplier p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_supplier c WHERE c.hk_supplier = p.hk_supplier
)
UNION ALL
SELECT 'hub_part -> sat_part' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_part p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_part c WHERE c.hk_part = p.hk_part
)
UNION ALL
SELECT 'hub_order -> sat_order' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.hub_order p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_order c WHERE c.hk_order = p.hk_order
)
UNION ALL
SELECT 'link_part_supplier -> sat_part_supplier' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.link_part_supplier p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_part_supplier c WHERE c.hk_part_supplier = p.hk_part_supplier
)
UNION ALL
SELECT 'link_lineitem -> sat_lineitem' AS relationship, count(*) AS missing_versions
FROM postgresql.dds.link_lineitem p
WHERE NOT EXISTS (
    SELECT 1 FROM postgresql.dds.sat_lineitem c WHERE c.hk_lineitem = p.hk_lineitem
)
ORDER BY 1;
