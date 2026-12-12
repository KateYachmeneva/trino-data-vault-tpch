# trino-data-vault-tpch

Учебный проект: слой DDS (detail data storage) по методологии Data Vault.
Данные берутся из каталога `tpch` в Trino (схема `tiny`), хранилище строится в PostgreSQL.

подготовлен [единый SQL-файл](Ячменева_Екатерина_Итоговое_ДЗ_Data_Vault_Trino.sql). Он создаёт таблицы, загружает данные и проверяет DDS.

## Источник данных

TPC-H — стандартный тест производительности аналитических баз данных.
Его данные описывают вымышленную оптовую компанию: клиентов, заказы, товары и поставщиков.

![Схема источника TPC-H: 8 таблиц и связи между ними](docs/tpch-schema.svg)

| Таблица | Одна строка — это | Первичный ключ |
|---|---|---|
| `region` | регион мира | `regionkey` |
| `nation` | страна | `nationkey` |
| `customer` | клиент | `custkey` |
| `supplier` | поставщик | `suppkey` |
| `part` | товар | `partkey` |
| `partsupp` | товар у конкретного поставщика: остаток и цена закупки | `partkey` + `suppkey` |
| `orders` | заказ клиента | `orderkey` |
| `lineitem` | позиция в заказе | `orderkey` + `linenumber` |

Даты есть только в `orders` (`orderdate`) и `lineitem` (`shipdate`, `commitdate`, `receiptdate`).

В спецификации у колонок есть приставки (`O_ORDERKEY`), в Trino их нет (`orderkey`).

Схема составлена по [спецификации TPC-H 3.0.1](https://www.tpc.org/TPC_Documents_Current_Versions/pdf/TPC-H_v3.0.1.pdf), раздел 1.2.

## Модель Data Vault

![Модель Data Vault: 6 хабов, 6 линков, 8 сателлитов](docs/data-vault-model.svg)

Хабы хранят бизнес-ключи и их хеши, линки связывают записи хабов, а сателлиты хранят версии описательных атрибутов. При загрузке сателлита скрипт сравнивает `hashdiff` с последней версией по `load_date`. Первая загрузка создаёт версию, а последующие добавляют версию при изменении атрибутов.

Исходник для draw.io: [docs/data-vault-model.drawio](docs/data-vault-model.drawio).
Служебные колонки (хеш-ключи, `load_date`, `record_source`, `hashdiff`) на схеме не показаны.

| Источник | Хаб | Линк | Сателлит |
|---|---|---|---|
| `region` | `hub_region` | — | `sat_region` |
| `nation` | `hub_nation` | `link_nation_region` | `sat_nation` |
| `customer` | `hub_customer` | `link_customer_nation` | `sat_customer` |
| `supplier` | `hub_supplier` | `link_supplier_nation` | `sat_supplier` |
| `part` | `hub_part` | — | `sat_part` |
| `partsupp` | — | `link_part_supplier` | `sat_part_supplier` |
| `orders` | `hub_order` | `link_order_customer` | `sat_order` |
| `lineitem` | — | `link_lineitem` | `sat_lineitem` |

Решения:

- **`partsupp` — линк.** Её ключ целиком состоит из чужих ключей: товара и поставщика.
- **`lineitem` — линк с `linenumber`.** Это зависимый ключ: без него не различить две строки заказа с одним товаром и поставщиком.
- **Линки ссылаются только на хабы**, а не друг на друга, чтобы их можно было загружать независимо.
- **Клиенты загружаются из `customer`, а не из `orders`**: у трети клиентов нет заказов.

## Загрузка за день

Создайте таблицы DDS скриптом `sql/01_ddl.sql`. Для дневной загрузки выполните
[sql/02_staging_daily.sql](sql/02_staging_daily.sql) целиком в одном сеансе Trino.
Укажите день в строке `EXECUTE load_daily_orders USING DATE '1995-03-15'`.
Скрипт пересоздаёт таблицы staging. В `stg.orders` попадают заказы с этой
`orderdate`, в `stg.lineitem` — все их позиции по `orderkey`. Остальные шесть
таблиц загружаются полностью. Для загрузки заказов за весь период используйте
[sql/02_staging.sql](sql/02_staging.sql).

После успешного заполнения staging выполните [sql/03_full_load.sql](sql/03_full_load.sql).
DDS накапливает данные за загруженные дни. Для проверки ключей, связей и
сателлитов запустите [sql/04_checks.sql](sql/04_checks.sql).

## Запуск в DBeaver

1. В терминале из корня проекта выполните `docker compose up -d`. Дождитесь статуса `healthy` у Trino в выводе `docker compose ps`.
2. В DBeaver выберите **Database → New Database Connection → Trino**. Укажите сервер `localhost`, порт `8080`, пользователя `guest`, оставьте поля базы/схемы и пароля пустыми. Нажмите **Test Connection**, затем **Finish**.
3. Через **File → Open File** откройте [единый SQL-файл](Ячменева_Екатерина_Итоговое_ДЗ_Data_Vault_Trino.sql). Если в заголовке вкладки указано `<none>`, щёлкните в редакторе, нажмите **Control + 9** и выберите подключение Trino на `localhost:8080`.
4. Выберите режим загрузки по таблице ниже. Оставьте активной одну строку `EXECUTE load_orders USING`.
5. Снимите выделение текста и выберите **SQL Editor → Execute SQL Script**. DBeaver выполнит блоки в одном сеансе. Блок 5 выведет три результата проверок качества. Успешная загрузка даёт нули в колонках с числом нарушений.

| Режим | Порядок блоков | Настройка перед запуском |
|---|---|---|
| Весь период | 1 → 2 → 2А → 3 → 4 → 5 | Используйте файл как есть. В блоке 2А уже включена команда `EXECUTE load_orders USING CAST(NULL AS date);`. |
| Один день | 1 → 2 → 2Б → 3 → 4 → 5 | Поставьте `--` перед командой `EXECUTE` в блоке 2А. В блоке 2Б уберите `--` перед `EXECUTE load_orders USING DATE '1995-03-15';` и укажите нужную дату. |

Блок 1 создаёт таблицы DDS. Блок 2 загружает шесть таблиц и готовит выборку заказов. Блок 3 берёт позиции выбранных заказов, блок 4 загружает хабы, линки и сателлиты. Staging пересоздаётся при каждом запуске, DDS накапливает данные.

## Демонстрация двух последовательных дней

Если DDS уже содержит полную загрузку, оба дня в ней уже есть. Для демонстрации используйте отдельные пустые схемы. Этот блок для терминала создаёт копии SQL-файлов с отдельными именами схем, а также staging-файл для второго дня. Запускайте из корня проекта. Последняя команда покажет папку, из которой нужно открывать файлы в DBeaver.

```sh
demo_dir=$(mktemp -d)
demo_id=$(basename "$demo_dir" | tr -cd '[:alnum:]' | tr '[:upper:]' '[:lower:]')
for file in 01_ddl 02_staging_daily 03_full_load 04_checks
do
    sed -e "s/postgresql\.stg/postgresql.stg_${demo_id}/g" \
        -e "s/postgresql\.dds/postgresql.dds_${demo_id}/g" \
        "sql/$file.sql" > "$demo_dir/$file.sql"
done
sed "s/1995-03-15/1995-03-16/g" "$demo_dir/02_staging_daily.sql" > "$demo_dir/02_day2.sql"
cat > "$demo_dir/counts.sql" <<SQL
SELECT (SELECT count(*) FROM postgresql.dds_${demo_id}.hub_order) AS orders,
       (SELECT count(*) FROM postgresql.dds_${demo_id}.link_lineitem) AS lineitems;
SQL
echo "$demo_dir"
```

Откройте файлы из полученной папки через **File → Open File**. Выполните `01_ddl.sql` один раз. Затем пройдите строки таблицы сверху вниз. Каждый раз выполните три файла по очереди и сохраните результат `counts.sql`.

| Запуск | Файлы в порядке выполнения | Заказов в DDS | Позиций в DDS | Прирост заказов / позиций |
|---|---|---:|---:|---:|
| 15 марта 1995 | `02_staging_daily.sql` → `03_full_load.sql` → `counts.sql` | 5 | 8 | +5 / +8 |
| 16 марта 1995 | `02_day2.sql` → `03_full_load.sql` → `counts.sql` | 15 | 47 | +10 / +39 |
| Повтор 16 марта | `02_day2.sql` → `03_full_load.sql` → `counts.sql` | 15 | 47 | 0 / 0 |

**Первый день, 15 марта 1995 года.** После дневной загрузки запрос `counts.sql` показал 5 заказов в `hub_order` и 8 позиций в `link_lineitem`.

![Результат counts.sql в DBeaver за первый день: orders = 5, lineitems = 8](docs/day-1-counts.png)

**Второй день, 16 марта 1995 года.** Загрузка добавила 10 заказов и 39 позиций. После двух дней в DDS стало 15 заказов и 47 позиций.

![Результат counts.sql в DBeaver после второго дня: orders = 15, lineitems = 47](docs/day-2-counts.png)

**Повторная загрузка за 16 марта 1995 года.** После повтора `counts.sql` снова показал 15 заказов и 47 позиций. Прирост по обеим таблицам составил 0 строк.

![Результат counts.sql после повторной загрузки за 16 марта: orders = 15, lineitems = 47](docs/day-2-repeat-counts.png)

На третьем запуске сохраните также вкладку **Statistics** сразу после `03_full_load.sql`. Ожидаются **Queries = 20** и **Updated Rows = 0**. У staging будет своя статистика, поскольку он заново копирует данные.

В конце выполните демонстрационную копию `04_checks.sql`. В первой вкладке ожидается ноль сирот по каждой из 13 ссылок, во второй — ноль повторов бизнес-ключей и хешей во всех 6 хабах, в третьей — ноль пропущенных версий по всем 8 сателлитам. В модели собственные сателлиты есть у всех шести хабов и у двух линков с описательными атрибутами (`link_part_supplier` и `link_lineitem`).
