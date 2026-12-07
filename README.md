# trino-data-vault-tpch

Учебный проект: слой DDS (detail data storage) по методологии Data Vault.
Данные берутся из каталога `tpch` в Trino (схема `tiny`), хранилище строится в PostgreSQL.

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
