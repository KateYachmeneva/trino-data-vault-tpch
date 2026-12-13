-- Снимки результатов для клиента 1, сохранённые сразу после каждой загрузки.

-- Первая загрузка
SELECT custkey, hub_rows, sat_versions, load_date, phone, hashdiff
FROM postgresql.dds_phone_95b495.first_load
ORDER BY load_date;

-- После изменения телефона
SELECT custkey, hub_rows, sat_versions, load_date, phone, hashdiff
FROM postgresql.dds_phone_95b495.phone_change
ORDER BY load_date;

-- После повторной загрузки
SELECT custkey, hub_rows, sat_versions, load_date, phone, hashdiff
FROM postgresql.dds_phone_95b495.repeat_load
ORDER BY load_date;
