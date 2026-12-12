# ДЗ 11 (11.12.2026) — Индексы

## Подготовка данных

Во временную таблицу `hw11_players` загрузил **400 000** синтетических записей. Взял три поля из таблицы игроков проекта: `player_id`, `nickname`, `mmr`. Значения MMR лежат в диапазоне от 0 до 11 999. Подобрал имена так, чтобы по 400 строк подходили под поиск по началу и по концу ника.

Запустил [queries.sql](queries.sql) целиком в PostgreSQL 18.4. Скрипт обновляет статистику через `ANALYZE`, прогоняет запросы без индексов, затем с B-tree и с Hash. Между этапами удаляются индексы предыдущего этапа. Временная таблица удаляется после `COMMIT`.

## Четыре запроса

Все запросы выбирают строки из `hw11_players`. Для каждого условия выполнил `EXPLAIN (ANALYZE, BUFFERS)` при каждой конфигурации.

| № | Условие | Строк в результате |
| --- | --- | ---: |
| 1 | `mmr > 11990` | 300 |
| 2 | `mmr = 8500` | 34 |
| 3 | `nickname LIKE '%pro'` | 400 |
| 4 | `nickname LIKE 'pro%'` | 400 |

## Без индексов

Все четыре запроса получили `Seq Scan`. PostgreSQL прочитал по 2 548 блоков временной таблицы на запрос и проверил условие для каждой из 400 000 строк. Фильтр отбросил 399 700, 399 966, 399 600 и 399 600 строк соответственно.

## Сравнение B-tree и Hash

В таблице указано фактическое время из `Execution Time` в миллисекундах за один прогон. `Bitmap Heap Scan` в этих планах получает позиции строк от дочернего `Bitmap Index Scan` и затем читает соответствующие страницы таблицы.

| № | Без индексов | B-tree | Hash |
| --- | --- | --- | --- |
| 1 | Seq Scan · 24.897 мс | Bitmap Heap Scan · 1.433 мс | Seq Scan · 36.135 мс |
| 2 | Seq Scan · 21.565 мс | Bitmap Heap Scan · 0.176 мс | Bitmap Heap Scan · 0.237 мс |
| 3 | Seq Scan · 39.338 мс | Seq Scan · 29.410 мс | Seq Scan · 47.027 мс |
| 4 | Seq Scan · 27.399 мс | Index Scan · 2.303 мс | Seq Scan · 24.371 мс |

В следующей таблице указаны `local hit` / `local read` из верхнего узла плана. `hit` означает попадание в буфер, `read` — загрузку блока в буфер. Для первого запроса с Hash PostgreSQL дополнительно записал 1 023 локальных блока (`written`). [Документация EXPLAIN](https://www.postgresql.org/docs/18/sql-explain.html)

| № | Без индексов | B-tree | Hash |
| --- | ---: | ---: | ---: |
| 1 | 0 / 2 548 | 101 / 202 | 0 / 2 548 |
| 2 | 0 / 2 548 | 20 / 17 | 14 / 22 |
| 3 | 0 / 2 548 | 111 / 2 437 | 13 / 2 535 |
| 4 | 0 / 2 548 | 119 / 285 | 0 / 2 548 |

- **B-tree** сработал для `>`, `=` и `LIKE 'pro%'`. Для префикса план показал диапазон от `pro` включительно до `prp` исключительно. Для `LIKE '%pro'` остался полный проход, поскольку шаблон задаёт конец строки. Для столбца `nickname` использовал сортировку `COLLATE "C"`. [Типы индексов PostgreSQL](https://www.postgresql.org/docs/18/indexes-types.html#INDEXES-TYPES-BTREE)
- **Hash** сработал для `=`. Для `>` и обоих шаблонов `LIKE` PostgreSQL сохранил полный проход. Разницу во времени между полными проходами нужно рассматривать вместе с состоянием буферов и числом обработанных блоков. [Hash в PostgreSQL](https://www.postgresql.org/docs/18/indexes-types.html#INDEXES-TYPES-HASH)

## Дополнительно — составной индекс

Для условия `mmr = 8500 AND nickname LIKE 'player1%'` сравнил B-tree по `mmr` и составной B-tree по `(mmr, nickname)`. Оба запроса вернули по 8 строк.

| Индекс | Блоки таблицы (`Heap Blocks: exact`) | Локальные блоки (`hit` / `read`) | Время |
| --- | ---: | ---: | ---: |
| `(mmr)` | 34 | 14 / 23 | 0.249 мс |
| `(mmr, nickname)` | 8 | 0 / 11 | 0.125 мс |

Индекс по `mmr` нашёл 34 кандидата. После чтения строк фильтр по нику отбросил 26 из них. Составной индекс использовал в `Index Cond` и равенство по MMR, и диапазон для префикса ника. Поэтому PostgreSQL обратился к 8 блокам таблицы вместо 34. [Составные индексы PostgreSQL](https://www.postgresql.org/docs/18/indexes-multicolumn.html)

## Планы выполнения

Планы в каждом блоке идут в порядке запросов из таблицы. В дополнительном опыте сначала приведён план для индекса по `mmr`, затем план для составного индекса.

<details>
<summary>Без индексов</summary>

```text
Seq Scan on hw11_players  (cost=0.00..7548.00 rows=278 width=21) (actual time=0.044..24.875 rows=300.00 loops=1)
  Filter: (mmr > 11990)
  Rows Removed by Filter: 399700
  Buffers: local read=2548
Planning:
  Buffers: shared hit=12
Planning Time: 0.085 ms
Execution Time: 24.897 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=33 width=21) (actual time=0.384..21.554 rows=34.00 loops=1)
  Filter: (mmr = 8500)
  Rows Removed by Filter: 399966
  Buffers: local read=2548
Planning:
  Buffers: shared hit=4 read=1
Planning Time: 0.088 ms
Execution Time: 21.565 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=40 width=21) (actual time=0.026..39.314 rows=400.00 loops=1)
  Filter: (nickname ~~ '%pro'::text)
  Rows Removed by Filter: 399600
  Buffers: local read=2548
Planning Time: 0.050 ms
Execution Time: 39.338 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=40 width=21) (actual time=0.127..27.374 rows=400.00 loops=1)
  Filter: (nickname ~~ 'pro%'::text)
  Rows Removed by Filter: 399600
  Buffers: local read=2548
Planning Time: 0.049 ms
Execution Time: 27.399 ms
```

</details>

<details>
<summary>B-tree</summary>

```text
Bitmap Heap Scan on hw11_players  (cost=6.58..811.12 rows=278 width=21) (actual time=0.070..1.410 rows=300.00 loops=1)
  Recheck Cond: (mmr > 11990)
  Heap Blocks: exact=300
  Buffers: local hit=101 read=202
  ->  Bitmap Index Scan on hw11_mmr_btree  (cost=0.00..6.51 rows=278 width=0) (actual time=0.027..0.027 rows=300.00 loops=1)
        Index Cond: (mmr > 11990)
        Index Searches: 1
        Buffers: local hit=3
Planning:
  Buffers: shared hit=5, local read=6
Planning Time: 0.263 ms
Execution Time: 1.433 ms

Bitmap Heap Scan on hw11_players  (cost=4.68..125.82 rows=33 width=21) (actual time=0.040..0.168 rows=34.00 loops=1)
  Recheck Cond: (mmr = 8500)
  Heap Blocks: exact=34
  Buffers: local hit=20 read=17
  ->  Bitmap Index Scan on hw11_mmr_btree  (cost=0.00..4.67 rows=33 width=0) (actual time=0.024..0.024 rows=34.00 loops=1)
        Index Cond: (mmr = 8500)
        Index Searches: 1
        Buffers: local hit=1 read=2
Planning Time: 0.036 ms
Execution Time: 0.176 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=40 width=21) (actual time=0.022..29.390 rows=400.00 loops=1)
  Filter: (nickname ~~ '%pro'::text)
  Rows Removed by Filter: 399600
  Buffers: local hit=111 read=2437
Planning:
  Buffers: shared hit=2
Planning Time: 0.045 ms
Execution Time: 29.410 ms

Index Scan using hw11_nickname_btree on hw11_players  (cost=0.42..8.44 rows=40 width=21) (actual time=0.038..2.272 rows=400.00 loops=1)
  Index Cond: ((nickname >= 'pro'::text) AND (nickname < 'prp'::text))
  Filter: (nickname ~~ 'pro%'::text)
  Index Searches: 1
  Buffers: local hit=119 read=285
Planning:
  Buffers: shared hit=19 read=3, local hit=5 read=3
Planning Time: 0.453 ms
Execution Time: 2.303 ms
```

</details>

<details>
<summary>Hash</summary>

```text
Seq Scan on hw11_players  (cost=0.00..7548.00 rows=278 width=21) (actual time=0.097..36.111 rows=300.00 loops=1)
  Filter: (mmr > 11990)
  Rows Removed by Filter: 399700
  Buffers: local read=2548 written=1023
Planning:
  Buffers: shared hit=9
Planning Time: 0.141 ms
Execution Time: 36.135 ms

Bitmap Heap Scan on hw11_players  (cost=4.26..125.40 rows=33 width=21) (actual time=0.070..0.225 rows=34.00 loops=1)
  Recheck Cond: (mmr = 8500)
  Heap Blocks: exact=34
  Buffers: local hit=14 read=22
  ->  Bitmap Index Scan on hw11_mmr_hash  (cost=0.00..4.25 rows=33 width=0) (actual time=0.044..0.044 rows=34.00 loops=1)
        Index Cond: (mmr = 8500)
        Index Searches: 1
        Buffers: local read=2
Planning Time: 0.071 ms
Execution Time: 0.237 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=40 width=21) (actual time=0.028..47.000 rows=400.00 loops=1)
  Filter: (nickname ~~ '%pro'::text)
  Rows Removed by Filter: 399600
  Buffers: local hit=13 read=2535
Planning:
  Buffers: shared hit=2
Planning Time: 0.048 ms
Execution Time: 47.027 ms

Seq Scan on hw11_players  (cost=0.00..7548.00 rows=40 width=21) (actual time=0.187..24.348 rows=400.00 loops=1)
  Filter: (nickname ~~ 'pro%'::text)
  Rows Removed by Filter: 399600
  Buffers: local read=2548
Planning:
  Buffers: shared hit=2
Planning Time: 0.081 ms
Execution Time: 24.371 ms
```

</details>

<details>
<summary>Составной индекс</summary>

```text
Bitmap Heap Scan on hw11_players  (cost=4.67..125.90 rows=8 width=21) (actual time=0.225..0.234 rows=8.00 loops=1)
  Recheck Cond: (mmr = 8500)
  Filter: (nickname ~~ 'player1%'::text)
  Rows Removed by Filter: 26
  Heap Blocks: exact=34
  Buffers: local hit=14 read=23
  ->  Bitmap Index Scan on hw11_mmr_btree  (cost=0.00..4.67 rows=33 width=0) (actual time=0.030..0.030 rows=34.00 loops=1)
        Index Cond: (mmr = 8500)
        Index Searches: 1
        Buffers: local read=3
Planning:
  Buffers: shared hit=7, local read=1
Planning Time: 0.169 ms
Execution Time: 0.249 ms

Bitmap Heap Scan on hw11_players  (cost=4.52..35.30 rows=8 width=21) (actual time=0.061..0.114 rows=8.00 loops=1)
  Recheck Cond: (mmr = 8500)
  Filter: (nickname ~~ 'player1%'::text)
  Heap Blocks: exact=8
  Buffers: local read=11
  ->  Bitmap Index Scan on hw11_mmr_nickname_btree  (cost=0.00..4.52 rows=8 width=0) (actual time=0.029..0.029 rows=8.00 loops=1)
        Index Cond: ((mmr = 8500) AND (nickname >= 'player1'::text) AND (nickname < 'player2'::text))
        Index Searches: 1
        Buffers: local read=3
Planning:
  Buffers: shared hit=7, local read=1
Planning Time: 0.184 ms
Execution Time: 0.125 ms
```

</details>

## Скриншоты выполнения

### 01_data_preparation

![01_data_preparation](screenshots/01_data_preparation.png)

### 02_no_index_range

![02_no_index_range](screenshots/02_no_index_range.png)

### 03_no_index_equal

![03_no_index_equal](screenshots/03_no_index_equal.png)

### 04_no_index_suffix

![04_no_index_suffix](screenshots/04_no_index_suffix.png)

### 05_no_index_prefix

![05_no_index_prefix](screenshots/05_no_index_prefix.png)

### 06_btree_range

![06_btree_range](screenshots/06_btree_range.png)

### 07_btree_equal

![07_btree_equal](screenshots/07_btree_equal.png)

### 08_btree_suffix

![08_btree_suffix](screenshots/08_btree_suffix.png)

### 09_btree_prefix

![09_btree_prefix](screenshots/09_btree_prefix.png)

### 10_hash_range

![10_hash_range](screenshots/10_hash_range.png)

### 11_hash_equal

![11_hash_equal](screenshots/11_hash_equal.png)

### 12_hash_suffix

![12_hash_suffix](screenshots/12_hash_suffix.png)

### 13_hash_prefix

![13_hash_prefix](screenshots/13_hash_prefix.png)

### 14_single_column_index

![14_single_column_index](screenshots/14_single_column_index.png)

### 15_composite_index

![15_composite_index](screenshots/15_composite_index.png)

