# Домашняя работа 10 — Триггеры и кроны

**Предметная область:** Dota 2  
**Схема:** `nf` из HW3, данные HW2–HW3.  
**Проверено:** PostgreSQL 17.12 с `pg_cron` 1.6.

## Порядок выполнения

Открыть Query Tool отдельной учебной базы со схемой `nf`. Если схемы нет, выполнить скрипты из [раздела «Как воспроизвести» HW3](../HW3/README.md#как-воспроизвести). Каждый пример запускается после создания его триггерной функции и триггера. Проверки вставляют, изменяют и удаляют строки внутри транзакций с `ROLLBACK`. Определения триггеров остаются в учебной базе, а исходные строки сохраняются.

Для части 3 в PostgreSQL должен быть установлен `pg_cron`. Настройки сервера приведены в начале этой части. Изображения показывают вывод `psql` из фактической проверки.

## 1. Триггеры

Четыре триггера работают на уровне строки и показывают `NEW` и `OLD` по два раза. Ещё два срабатывают на уровне оператора. Для обоих уровней есть примеры `BEFORE` и `AFTER`.

### 1.1. `BEFORE INSERT`, уровень строки, `NEW`

Перед добавлением игрока убираем пробелы по краям никнейма. Изменённая строка возвращается в `INSERT` через `RETURN NEW`.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_trim_nickname()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.nickname := trim(NEW.nickname);
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_trim_nickname
BEFORE INSERT ON nf.players
FOR EACH ROW
EXECUTE FUNCTION nf.hw10_trim_nickname();
```

```sql
BEGIN;
INSERT INTO nf.players (nickname, mmr) VALUES ('  HW10_Player  ', 9000);
SELECT '[' || nickname || ']' AS nickname
FROM nf.players
WHERE nickname = 'HW10_Player';
ROLLBACK;
```

![Вставлен никнейм HW10_Player без пробелов](screenshots/01_trim_nickname.png)

### 1.2. `BEFORE DELETE`, уровень строки, `OLD`

Перед удалением предмета выводим его название и цену из `OLD`. Возврат `OLD` разрешает удаление строки.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_item_before_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Удаляется предмет % ценой %', OLD.name, OLD.cost;
    RETURN OLD;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_item_before_delete
BEFORE DELETE ON nf.items
FOR EACH ROW
EXECUTE FUNCTION nf.hw10_item_before_delete();
```

```sql
BEGIN;
INSERT INTO nf.items (name, cost) VALUES ('HW10_Item', 450);
DELETE FROM nf.items WHERE name = 'HW10_Item';
ROLLBACK;
```

![Перед удалением выведены название HW10_Item и цена 450](screenshots/02_item_before_delete.png)

### 1.3. `AFTER INSERT`, уровень строки, `NEW`

После добавления команды выводим её название из `NEW`. Одна команда `INSERT` добавляет две строки и вызывает два уведомления.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_team_after_insert()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Добавлена команда %', NEW.name;
    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_team_after_insert
AFTER INSERT ON nf.teams
FOR EACH ROW
EXECUTE FUNCTION nf.hw10_team_after_insert();
```

```sql
BEGIN;
INSERT INTO nf.teams (name) VALUES ('HW10_Team_A'), ('HW10_Team_B');
ROLLBACK;
```

![Два уведомления для INSERT двух команд](screenshots/03_team_after_insert.png)

### 1.4. `AFTER DELETE`, уровень строки, `OLD`

После удаления режима игры выводим его прежнее название из `OLD`.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_mode_after_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Удалён режим игры %', OLD.mode_name;
    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_mode_after_delete
AFTER DELETE ON nf.gamemodes
FOR EACH ROW
EXECUTE FUNCTION nf.hw10_mode_after_delete();
```

```sql
BEGIN;
INSERT INTO nf.gamemodes (mode_name) VALUES ('HW10_Mode');
DELETE FROM nf.gamemodes WHERE mode_name = 'HW10_Mode';
ROLLBACK;
```

![После удаления выведено название режима HW10_Mode](screenshots/04_mode_after_delete.png)

### 1.5. `BEFORE UPDATE`, уровень оператора

Перед обновлением MMR выводим одно уведомление на команду `UPDATE`. Проверка затрагивает двух игроков.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_mmr_before_update()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Запущено обновление MMR';
    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_mmr_before_update
BEFORE UPDATE OF mmr ON nf.players
FOR EACH STATEMENT
EXECUTE FUNCTION nf.hw10_mmr_before_update();
```

```sql
BEGIN;
UPDATE nf.players SET mmr = mmr + 100
WHERE nickname IN ('Yatoro', 'Collapse');
ROLLBACK;
```

![Одно уведомление для UPDATE двух строк](screenshots/05_mmr_before_update.png)

### 1.6. `AFTER INSERT`, уровень оператора

После вставки матчей выводим общее количество матчей. Триггер срабатывает один раз на оператор, поэтому при вставке двух строк выводится один итог.

```sql
CREATE OR REPLACE FUNCTION nf.hw10_matches_after_insert()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    match_count bigint;
BEGIN
    SELECT COUNT(*) INTO match_count FROM nf.matches;
    RAISE NOTICE 'Матчей после вставки: %', match_count;
    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER hw10_matches_after_insert
AFTER INSERT ON nf.matches
FOR EACH STATEMENT
EXECUTE FUNCTION nf.hw10_matches_after_insert();
```

```sql
BEGIN;
INSERT INTO nf.matches (duration_sec) VALUES (1800), (2400);
ROLLBACK;
```

![Одно уведомление для INSERT двух строк, всего матчей стало шесть](screenshots/06_matches_after_insert.png)

## 2. Список триггеров

Показываем имена триггеров схемы `nf`, таблицы, операции, время и уровень выполнения.

```sql
SELECT trigger_name, event_object_table, event_manipulation,
       action_timing, action_orientation
FROM information_schema.triggers
WHERE trigger_schema = 'nf';
```

![Список шести триггеров схемы nf](screenshots/07_triggers.png)

## 3. Задания pg_cron

В конфигурации сервера нужно загрузить `pg_cron` через `shared_preload_libraries` и задать `cron.database_name` равным имени учебной базы. После перезапуска подключиться к этой базе и выполнить `CREATE EXTENSION` с правами суперпользователя. Для локальной проверки можно включить `cron.use_background_workers = on`, чтобы задания выполнялись внутри PostgreSQL. В уже настроенной среде использовать учебную базу, в которой доступны и схема `nf`, и расширение `pg_cron`.

```sql
CREATE EXTENSION IF NOT EXISTS pg_cron;
```

Все три задания выполняются каждую минуту, чтобы можно было сразу проверить их работу. Каждая команда читает данные и вычисляет один показатель. История запусков показывает статус выполнения и число строк результата, а значение показателя можно увидеть, выполнив команду из `cron.job` вручную.

### 3.1. Подсчитать матчи

```sql
SELECT cron.schedule(
    'hw10_match_count',
    '* * * * *',
    'SELECT COUNT(*) FROM nf.matches'
);
```

![pg_cron вернул ID задания подсчёта матчей](screenshots/08_cron_match_count.png)

### 3.2. Вычислить средний MMR игроков

```sql
SELECT cron.schedule(
    'hw10_avg_mmr',
    '* * * * *',
    'SELECT AVG(mmr) FROM nf.players'
);
```

![pg_cron вернул ID задания среднего MMR](screenshots/09_cron_avg_mmr.png)

### 3.3. Найти максимальную цену предмета

```sql
SELECT cron.schedule(
    'hw10_max_item_cost',
    '* * * * *',
    'SELECT MAX(cost) FROM nf.items'
);
```

![pg_cron вернул ID задания максимальной цены предмета](screenshots/10_cron_max_item_cost.png)

### 3.4. Список заданий

```sql
SELECT jobid, jobname, schedule, command
FROM cron.job;
```

![Три зарегистрированных задания pg_cron](screenshots/11_cron_jobs.png)

### 3.5. История запусков

После наступления следующей минуты выполнить запрос. `succeeded` означает, что команда выполнилась успешно. В этом запуске `SELECT 1` в `return_message` означает, что запрос вернул одну строку. Поле `jobid` связывает строку истории с заданием из предыдущего запроса.

```sql
SELECT jobid, status, return_message, start_time
FROM cron.job_run_details;
```

![В истории есть успешный запуск каждого из трёх заданий](screenshots/12_cron_runs.png)
