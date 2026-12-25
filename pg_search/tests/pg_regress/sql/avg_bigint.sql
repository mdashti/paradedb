CREATE EXTENSION IF NOT EXISTS pg_search;

CREATE TABLE avg_bigint_t (id int PRIMARY KEY, body text, grp int4, c int8);
INSERT INTO avg_bigint_t VALUES
    (1, 'x', 1, 9223372036854775807),
    (2, 'x', 1, -9223372036854775808),
    (3, 'x', 1, 0),
    (4, 'x', 2, 9007199254740993),
    (5, 'x', 2, 0),
    (6, 'x', 2, NULL),
    (7, 'x', 3, 9223372036854775807),
    (8, 'x', 3, 9223372036854775807),
    (9, 'x', 4, NULL);
CREATE INDEX avg_bigint_t_idx ON avg_bigint_t USING paradedb (id, body, grp, c);

SET max_parallel_workers_per_gather = 0;
SET paradedb.enable_aggregate_custom_scan TO on;

-- avg(int8) runs in the DataFusion aggregate backend, and Postgres divides the exact sum
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT avg(c) FROM avg_bigint_t WHERE body @@@ 'x';
SELECT avg(c) FROM avg_bigint_t WHERE body @@@ 'x';

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT avg(c), sum(c) FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 1;
SELECT avg(c), sum(c) FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 1;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x' GROUP BY grp ORDER BY grp;
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x' GROUP BY grp ORDER BY grp;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT avg(c) = 4503599627370496.5::numeric AS exact
FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 2;
SELECT avg(c) = 4503599627370496.5::numeric AS exact
FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 2;

-- Postgres sorts and filters on the exact average
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp ORDER BY avg(c) DESC NULLS LAST, grp LIMIT 2;
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp ORDER BY avg(c) DESC NULLS LAST, grp LIMIT 2;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) > 4503599627370496 ORDER BY grp;
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) > 4503599627370496 ORDER BY grp;

-- A null test does not read the average, so it stays in the Aggregate Scan
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) IS NOT NULL ORDER BY grp;
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) IS NOT NULL ORDER BY grp;

-- Parity
SET paradedb.enable_aggregate_custom_scan TO off;
SELECT avg(c) FROM avg_bigint_t WHERE body @@@ 'x';
SELECT avg(c), sum(c) FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 1;
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x' GROUP BY grp ORDER BY grp;
SELECT avg(c) = 4503599627370496.5::numeric AS exact
FROM avg_bigint_t WHERE body @@@ 'x' AND grp = 2;
SELECT grp, avg(c) FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp ORDER BY avg(c) DESC NULLS LAST, grp LIMIT 2;
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) > 4503599627370496 ORDER BY grp;
SELECT grp FROM avg_bigint_t WHERE body @@@ 'x'
GROUP BY grp HAVING avg(c) IS NOT NULL ORDER BY grp;

RESET paradedb.enable_aggregate_custom_scan;
RESET max_parallel_workers_per_gather;
DROP TABLE avg_bigint_t;
