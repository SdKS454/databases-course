# Домашняя работа 9 — Хранимые процедуры и функции

**Предметная область:** Dota 2  
**Схема:** `nf` из HW3  
**Проверено:** PostgreSQL 16, исходные данные HW2 после UPDATE и миграции HW3.

## Задание

Три процедуры и запрос их просмотра; три функции, ещё три функции с переменными и запрос просмотра функций; один блок DO; примеры IF, CASE, WHILE, EXCEPTION и RAISE. В примерах ниже конструкции входят в состав требуемых процедур, функций и блока DO.

## Выполнение

Открыть Query Tool отдельной учебной базы со схемой `nf` из HW3. Если схемы нет, выполнить по порядку `HW2/create_tables.sql`, `HW2/alter_tables.sql`, `HW2/insert_data.sql`, `HW2/update_data.sql`, `HW3/normalized_schema.sql` и `HW3/migrate_to_nf.sql`. Эти подготовительные скрипты пересоздают таблицы и схему; не запускать их повторно в заполненной базе.

Выполнять определения перед вызовами. Примеры процедур изменяют MMR и добавляют предмет; их проверка выполняется в транзакциях с ROLLBACK. Данные исходных таблиц после примеров сохраняются. Созданные процедуры и функции остаются в схеме `nf`. Результаты ниже получены в отдельной базе; на других данных они могут отличаться.

## 1. Процедура: изменить MMR игрока — IF

Процедура принимает имя игрока и новый MMR; отрицательное значение не записывается.

```sql
CREATE OR REPLACE PROCEDURE nf.hw9_set_mmr(p_nickname text, p_mmr integer)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_mmr >= 0 THEN
        UPDATE nf.players SET mmr = p_mmr WHERE nickname = p_nickname;
    ELSE
        RAISE NOTICE 'MMR не может быть отрицательным';
    END IF;
END;
$$;
```

**Создание:**

```text
CREATE PROCEDURE
```

**Проверка:**

```sql
BEGIN;
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
CALL nf.hw9_set_mmr('Yatoro', 12000);
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
CALL nf.hw9_set_mmr('Yatoro', -1);
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
ROLLBACK;
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
```

**Результат:**

```text
BEGIN
 nickname |  mmr  
----------+-------
 Yatoro   | 12500
(1 row)

CALL
 nickname |  mmr  
----------+-------
 Yatoro   | 12000
(1 row)

NOTICE:  MMR не может быть отрицательным
CALL
 nickname |  mmr  
----------+-------
 Yatoro   | 12000
(1 row)

ROLLBACK
 nickname |  mmr  
----------+-------
 Yatoro   | 12500
(1 row)
```


## 2. Процедура: обратный отсчёт — WHILE и RAISE

Процедура выводит числа от заданного до единицы.

```sql
CREATE OR REPLACE PROCEDURE nf.hw9_countdown(p_number integer)
LANGUAGE plpgsql
AS $$
BEGIN
    WHILE p_number > 0 LOOP
        RAISE NOTICE 'Отсчёт: %', p_number;
        p_number := p_number - 1;
    END LOOP;
END;
$$;
```

**Создание:**

```text
CREATE PROCEDURE
```

**Проверка:**

```sql
CALL nf.hw9_countdown(3);
```

**Результат:**

```text
NOTICE:  Отсчёт: 3
NOTICE:  Отсчёт: 2
NOTICE:  Отсчёт: 1
CALL
```


## 3. Процедура: добавить предмет — EXCEPTION

Процедура добавляет предмет. Если предмет с таким названием уже есть, процедура перехватывает нарушение уникальности и выводит уведомление через `RAISE NOTICE`.

```sql
CREATE OR REPLACE PROCEDURE nf.hw9_add_item(p_name text, p_cost integer)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO nf.items (name, cost) VALUES (p_name, p_cost);
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'Предмет % уже существует', p_name;
END;
$$;
```

**Создание:**

```text
CREATE PROCEDURE
```

**Проверка:**

```sql
BEGIN;
CALL nf.hw9_add_item('HW9 Test Item', 200);
SELECT name, cost FROM nf.items WHERE name = 'HW9 Test Item';
CALL nf.hw9_add_item('Tango', 100);
SELECT name, cost FROM nf.items WHERE name = 'Tango';
ROLLBACK;
SELECT count(*) AS test_items FROM nf.items WHERE name = 'HW9 Test Item';
```

**Результат:**

```text
BEGIN
CALL
     name      | cost 
---------------+------
 HW9 Test Item |  200
(1 row)

NOTICE:  Предмет Tango уже существует
CALL
 name  | cost 
-------+------
 Tango |  100
(1 row)

ROLLBACK
 test_items 
------------
          0
(1 row)
```


## 4. Просмотр всех процедур схемы nf

```sql
SELECT routine_name FROM information_schema.routines
WHERE routine_schema = 'nf' AND routine_type = 'PROCEDURE';
```

**Результат:**

```text
routine_name  
---------------
 hw9_set_mmr
 hw9_countdown
 hw9_add_item
(3 rows)
```


## 5. Функция: длительность матча в минутах

Функция переводит секунды в минуты.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_minutes(p_seconds integer)
RETURNS numeric
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN p_seconds / 60.0;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_minutes(1800);
```

**Результат:**

```text
hw9_minutes     
---------------------
 30.0000000000000000
(1 row)
```


## 6. Функция: сумма убийств и ассистов

Функция складывает убийства и ассисты.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_kill_participation(p_kills integer, p_assists integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN p_kills + p_assists;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_kill_participation(10, 15);
```

**Результат:**

```text
hw9_kill_participation 
------------------------
                     25
(1 row)
```


## 7. Функция: категория матча — CASE

Функция определяет категорию по длительности матча в секундах.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_match_category(p_seconds integer)
RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    CASE
        WHEN p_seconds < 1800 THEN RETURN 'Короткий';
        WHEN p_seconds < 3600 THEN RETURN 'Средний';
        ELSE RETURN 'Долгий';
    END CASE;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_match_category(1200), nf.hw9_match_category(2400), nf.hw9_match_category(4000);
```

**Результат:**

```text
hw9_match_category | hw9_match_category | hw9_match_category 
--------------------+--------------------+--------------------
 Короткий           | Средний            | Долгий
(1 row)
```


## 8. Функция с переменной: число игроков команды

Переменная хранит количество игроков команды.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_player_count(p_team_name text)
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    player_count integer;
BEGIN
    SELECT COUNT(*) INTO player_count
    FROM nf.players p JOIN nf.teams t ON p.team_id = t.team_id
    WHERE t.name = p_team_name;
    RETURN player_count;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_player_count('Team Spirit');
```

**Результат:**

```text
hw9_player_count 
------------------
                3
(1 row)
```


## 9. Функция с переменной: цена предмета

Переменная хранит цену предмета. Если предмет не найден, результат NULL.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_item_cost(p_name text)
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    item_cost integer;
BEGIN
    SELECT cost INTO item_cost FROM nf.items WHERE name = p_name;
    RETURN item_cost;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_item_cost('Tango');
```

**Результат:**

```text
hw9_item_cost 
---------------
           100
(1 row)
```


## 10. Функция с переменной: число матчей

Переменная хранит количество матчей в схеме.

```sql
CREATE OR REPLACE FUNCTION nf.hw9_match_count()
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    match_count integer;
BEGIN
    SELECT COUNT(*) INTO match_count FROM nf.matches;
    RETURN match_count;
END;
$$;
```

**Создание:**

```text
CREATE FUNCTION
```

**Проверка:**

```sql
SELECT nf.hw9_match_count();
```

**Результат:**

```text
hw9_match_count 
-----------------
               4
(1 row)
```


## 11. Просмотр всех функций схемы nf

```sql
SELECT routine_name FROM information_schema.routines
WHERE routine_schema = 'nf' AND routine_type = 'FUNCTION';
```

**Результат:**

```text
routine_name      
------------------------
 hw9_minutes
 hw9_match_count
 hw9_kill_participation
 hw9_match_category
 hw9_player_count
 hw9_item_cost
(6 rows)
```


## 12. Блок DO и RAISE

Анонимный блок подсчитывает игроков и выводит сообщение. Постоянный объект не создаётся.

```sql
DO $$
DECLARE
    player_count integer;
BEGIN
    SELECT COUNT(*) INTO player_count FROM nf.players;
    RAISE NOTICE 'Всего игроков: %', player_count;
END;
$$ LANGUAGE plpgsql;
```

**Результат:**

```text
NOTICE:  Всего игроков: 5
DO
```


## Скриншоты выполнения

### 01_procedure_if_after

![01_procedure_if_after](screenshots/01_procedure_if_after.png)

### 01_procedure_if_before

![01_procedure_if_before](screenshots/01_procedure_if_before.png)

### 01_procedure_if_invalid

![01_procedure_if_invalid](screenshots/01_procedure_if_invalid.png)

### 01_procedure_if_notice

![01_procedure_if_notice](screenshots/01_procedure_if_notice.png)

### 01_procedure_if_rollback

![01_procedure_if_rollback](screenshots/01_procedure_if_rollback.png)

### 02_procedure_while

![02_procedure_while](screenshots/02_procedure_while.png)

### 03_procedure_exception_check

![03_procedure_exception_check](screenshots/03_procedure_exception_check.png)

### 03_procedure_exception_insert

![03_procedure_exception_insert](screenshots/03_procedure_exception_insert.png)

### 03_procedure_exception_notice

![03_procedure_exception_notice](screenshots/03_procedure_exception_notice.png)

### 03_procedure_exception_rollback

![03_procedure_exception_rollback](screenshots/03_procedure_exception_rollback.png)

### 04_procedures_list

![04_procedures_list](screenshots/04_procedures_list.png)

### 05_function_minutes

![05_function_minutes](screenshots/05_function_minutes.png)

### 06_function_kills

![06_function_kills](screenshots/06_function_kills.png)

### 07_function_case

![07_function_case](screenshots/07_function_case.png)

### 08_function_player_count

![08_function_player_count](screenshots/08_function_player_count.png)

### 09_function_item_cost

![09_function_item_cost](screenshots/09_function_item_cost.png)

### 10_function_match_count

![10_function_match_count](screenshots/10_function_match_count.png)

### 11_functions_list

![11_functions_list](screenshots/11_functions_list.png)

### 12_do_raise

![12_do_raise](screenshots/12_do_raise.png)

