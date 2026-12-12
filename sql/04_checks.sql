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
