CREATE EXTENSION IF NOT EXISTS pg_search;

CREATE TABLE float_group_by_t (id int PRIMARY KEY, d double precision, r real);
CREATE INDEX float_group_by_t_idx ON float_group_by_t USING paradedb (id, d, r);

-- One segment per statement, so a NaN group has rows in more than one segment.
SET paradedb.global_mutable_segment_rows = 0;
INSERT INTO float_group_by_t VALUES
    (1, 1, 1), (2, 0.1, 0.1), (3, 'NaN', 'NaN'), (4, NULL, NULL);
INSERT INTO float_group_by_t VALUES
    (5, 2.5, 2.5), (6, 3, 3), (7, -4, -4), (8, 0.1, 0.1);
INSERT INTO float_group_by_t VALUES
    (9, 'NaN', 'NaN'), (10, 'Infinity', 'Infinity'), (11, '-Infinity', '-Infinity'),
    (12, NULL, NULL);
RESET paradedb.global_mutable_segment_rows;

SET max_parallel_workers_per_gather = 0;
SET paradedb.enable_aggregate_custom_scan TO on;

-- Whole numbers and fractions order by value, and NaN is one group above Infinity
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d;
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 3;
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 3;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT d, COUNT(*) FROM float_group_by_t
WHERE id @@@ pdb.all() GROUP BY d ORDER BY d DESC NULLS LAST LIMIT 3;
SELECT d, COUNT(*) FROM float_group_by_t
WHERE id @@@ pdb.all() GROUP BY d ORDER BY d DESC NULLS LAST LIMIT 3;

-- A real key
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT r, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;
SELECT r, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;

-- MIN and MAX of a group that holds only an infinity or a NaN
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT r, MIN(d), MAX(d) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;
SELECT r, MIN(d), MAX(d) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;

-- The key alone, with a LIMIT that a NaN must not take a place in
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT d FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 4;
SELECT d FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 4;

-- DISTINCT returns NaN once, with and without a LIMIT that cuts it
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 20;
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 20;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 2;
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 2;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT DISTINCT r FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY r DESC NULLS LAST LIMIT 2;
SELECT DISTINCT r FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY r DESC NULLS LAST LIMIT 2;

-- Parity
SET paradedb.enable_aggregate_custom_scan TO off;
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d;
SELECT d, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 3;
SELECT d, COUNT(*) FROM float_group_by_t
WHERE id @@@ pdb.all() GROUP BY d ORDER BY d DESC NULLS LAST LIMIT 3;
SELECT r, COUNT(*) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;
SELECT r, MIN(d), MAX(d) FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY r ORDER BY r;
SELECT d FROM float_group_by_t WHERE id @@@ pdb.all() GROUP BY d ORDER BY d LIMIT 4;
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 20;
SELECT DISTINCT d FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY d LIMIT 2;
SELECT DISTINCT r FROM float_group_by_t WHERE id @@@ pdb.all() ORDER BY r DESC NULLS LAST LIMIT 2;

RESET paradedb.enable_aggregate_custom_scan;
RESET max_parallel_workers_per_gather;
DROP TABLE float_group_by_t;
