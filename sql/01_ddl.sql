-- Этап 3. Схема dds и таблицы Data Vault.
-- Выполняется в Trino. postgresql - имя каталога PostgreSQL в Trino,
-- список каталогов покажет команда SHOW CATALOGS.
--
-- Первичные ключи указаны в комментариях: Trino не умеет создавать
-- PRIMARY KEY в PostgreSQL. Уникальность обеспечивает код загрузки.

CREATE SCHEMA IF NOT EXISTS postgresql.dds;

-- ============ ХАБЫ ============

-- Ключ: hk_customer
CREATE TABLE IF NOT EXISTS postgresql.dds.hub_customer (
    hk_customer   varchar(32)  NOT NULL,  -- хеш от custkey
    custkey       bigint       NOT NULL,  -- бизнес-ключ из источника
    load_date     timestamp(6) NOT NULL,  -- когда ключ впервые загружен
    record_source varchar(50)  NOT NULL   -- откуда загружен
);

-- TODO: hub_region, hub_nation, hub_supplier, hub_part, hub_order

-- ============ ЛИНКИ ============

-- Ключ: hk_customer_nation
CREATE TABLE IF NOT EXISTS postgresql.dds.link_customer_nation (
    hk_customer_nation varchar(32)  NOT NULL,  -- хеш от custkey + nationkey
    hk_customer        varchar(32)  NOT NULL,  -- ссылка на hub_customer
    hk_nation          varchar(32)  NOT NULL,  -- ссылка на hub_nation
    load_date          timestamp(6) NOT NULL,
    record_source      varchar(50)  NOT NULL
);

-- TODO: link_nation_region, link_supplier_nation, link_order_customer,
--       link_part_supplier, link_lineitem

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

-- TODO: sat_region, sat_nation, sat_supplier, sat_part, sat_order,
--       sat_part_supplier, sat_lineitem
