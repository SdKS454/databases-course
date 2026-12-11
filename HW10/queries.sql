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

BEGIN;
INSERT INTO nf.players (nickname, mmr) VALUES ('  HW10_Player  ', 9000);
SELECT '[' || nickname || ']' AS nickname
FROM nf.players
WHERE nickname = 'HW10_Player';
ROLLBACK;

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

BEGIN;
INSERT INTO nf.items (name, cost) VALUES ('HW10_Item', 450);
DELETE FROM nf.items WHERE name = 'HW10_Item';
ROLLBACK;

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

BEGIN;
INSERT INTO nf.teams (name) VALUES ('HW10_Team_A'), ('HW10_Team_B');
ROLLBACK;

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

BEGIN;
INSERT INTO nf.gamemodes (mode_name) VALUES ('HW10_Mode');
DELETE FROM nf.gamemodes WHERE mode_name = 'HW10_Mode';
ROLLBACK;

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

BEGIN;
UPDATE nf.players SET mmr = mmr + 100
WHERE nickname IN ('Yatoro', 'Collapse');
ROLLBACK;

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

BEGIN;
INSERT INTO nf.matches (duration_sec) VALUES (1800), (2400);
ROLLBACK;

SELECT trigger_name, event_object_table, event_manipulation,
       action_timing, action_orientation
FROM information_schema.triggers
WHERE trigger_schema = 'nf';

CREATE EXTENSION IF NOT EXISTS pg_cron;

SELECT cron.schedule(
    'hw10_match_count',
    '* * * * *',
    'SELECT COUNT(*) FROM nf.matches'
);

SELECT cron.schedule(
    'hw10_avg_mmr',
    '* * * * *',
    'SELECT AVG(mmr) FROM nf.players'
);

SELECT cron.schedule(
    'hw10_max_item_cost',
    '* * * * *',
    'SELECT MAX(cost) FROM nf.items'
);

SELECT jobid, jobname, schedule, command
FROM cron.job;

SELECT jobid, status, return_message, start_time
FROM cron.job_run_details;
