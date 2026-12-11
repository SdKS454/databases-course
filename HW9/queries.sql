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

BEGIN;
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
CALL nf.hw9_set_mmr('Yatoro', 12000);
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
CALL nf.hw9_set_mmr('Yatoro', -1);
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';
ROLLBACK;
SELECT nickname, mmr FROM nf.players WHERE nickname = 'Yatoro';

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

CALL nf.hw9_countdown(3);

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

BEGIN;
CALL nf.hw9_add_item('HW9 Test Item', 200);
SELECT name, cost FROM nf.items WHERE name = 'HW9 Test Item';
CALL nf.hw9_add_item('Tango', 100);
SELECT name, cost FROM nf.items WHERE name = 'Tango';
ROLLBACK;
SELECT count(*) AS test_items FROM nf.items WHERE name = 'HW9 Test Item';

SELECT routine_name FROM information_schema.routines
WHERE routine_schema = 'nf' AND routine_type = 'PROCEDURE';

CREATE OR REPLACE FUNCTION nf.hw9_minutes(p_seconds integer)
RETURNS numeric
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN p_seconds / 60.0;
END;
$$;

SELECT nf.hw9_minutes(1800);

CREATE OR REPLACE FUNCTION nf.hw9_kill_participation(p_kills integer, p_assists integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN p_kills + p_assists;
END;
$$;

SELECT nf.hw9_kill_participation(10, 15);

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

SELECT nf.hw9_match_category(1200), nf.hw9_match_category(2400), nf.hw9_match_category(4000);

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

SELECT nf.hw9_player_count('Team Spirit');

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

SELECT nf.hw9_item_cost('Tango');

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

SELECT nf.hw9_match_count();

SELECT routine_name FROM information_schema.routines
WHERE routine_schema = 'nf' AND routine_type = 'FUNCTION';

DO $$
DECLARE
    player_count integer;
BEGIN
    SELECT COUNT(*) INTO player_count FROM nf.players;
    RAISE NOTICE 'Всего игроков: %', player_count;
END;
$$ LANGUAGE plpgsql;
