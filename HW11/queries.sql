BEGIN;

CREATE TEMP TABLE hw11_players (
    player_id integer NOT NULL,
    nickname text COLLATE "C" NOT NULL,
    mmr integer NOT NULL
) ON COMMIT DROP;

INSERT INTO hw11_players (player_id, nickname, mmr)
SELECT id,
       CASE
           WHEN id % 1000 = 0 THEN 'pro' || lpad(id::text, 6, '0')
           WHEN id % 1000 = 1 THEN 'player' || lpad(id::text, 6, '0') || 'pro'
           ELSE 'player' || lpad(id::text, 6, '0')
       END,
       (id * 7919::bigint % 12000)::integer
FROM generate_series(1, 400000) AS players(id);

ANALYZE hw11_players;

SELECT count(*) AS player_count FROM hw11_players;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr > 11990;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr = 8500;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE '%pro';

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE 'pro%';

CREATE INDEX hw11_mmr_btree ON hw11_players USING btree (mmr);
CREATE INDEX hw11_nickname_btree ON hw11_players USING btree (nickname);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr > 11990;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr = 8500;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE '%pro';

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE 'pro%';

DROP INDEX pg_temp.hw11_mmr_btree, pg_temp.hw11_nickname_btree;

CREATE INDEX hw11_mmr_hash ON hw11_players USING hash (mmr);
CREATE INDEX hw11_nickname_hash ON hw11_players USING hash (nickname);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr > 11990;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr = 8500;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE '%pro';

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE nickname LIKE 'pro%';

DROP INDEX pg_temp.hw11_mmr_hash, pg_temp.hw11_nickname_hash;

CREATE INDEX hw11_mmr_btree ON hw11_players USING btree (mmr);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr = 8500 AND nickname LIKE 'player1%';

DROP INDEX pg_temp.hw11_mmr_btree;

CREATE INDEX hw11_mmr_nickname_btree ON hw11_players USING btree (mmr, nickname);

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM hw11_players WHERE mmr = 8500 AND nickname LIKE 'player1%';

COMMIT;
