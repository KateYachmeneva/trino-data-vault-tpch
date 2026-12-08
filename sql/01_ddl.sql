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
