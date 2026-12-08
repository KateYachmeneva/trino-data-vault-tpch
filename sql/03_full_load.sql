-- Этап 5. Полная загрузка из staging в dds.
-- Выполняется в Trino после 01_ddl.sql и 02_staging.sql.
--
-- Скрипт можно запускать повторно, дублей не будет:
--   хаб и линк  - добавляем только ключи, которых ещё нет;
--   сателлит    - добавляем строку, только если описание новое или изменилось.
--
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

-- TODO: hub_region, hub_nation, hub_supplier, hub_part, hub_order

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

-- TODO: link_nation_region, link_supplier_nation, link_order_customer,
--       link_part_supplier, link_lineitem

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

-- TODO: sat_region, sat_nation, sat_supplier, sat_part, sat_order,
--       sat_part_supplier, sat_lineitem
