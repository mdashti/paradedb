CREATE EXTENSION IF NOT EXISTS pg_search;

CREATE TABLE float_nan_order_t (id int PRIMARY KEY, d double precision, r real);
CREATE INDEX float_nan_order_t_idx ON float_nan_order_t USING paradedb (id, d, r);

-- Two immutable segments and a mutable one. Row 7 holds a NaN with the sign bit set.
SET paradedb.global_mutable_segment_rows = 0;
INSERT INTO float_nan_order_t VALUES
    (1, 5, 5), (2, 'NaN', 'NaN'), (3, 'Infinity', 'Infinity'), (4, NULL, NULL);
INSERT INTO float_nan_order_t VALUES
    (5, 1, 1), (6, '-Infinity', '-Infinity'), (7, -('NaN'::float8), -('NaN'::real));
RESET paradedb.global_mutable_segment_rows;
INSERT INTO float_nan_order_t VALUES (8, 3, 3), (9, 'NaN', 'NaN');

SET max_parallel_workers_per_gather = 0;

-- Top K: NaN is above Infinity
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC, id LIMIT 5;
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC, id LIMIT 5;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC NULLS LAST, id LIMIT 4;
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC NULLS LAST, id LIMIT 4;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id, r FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY r ASC, id LIMIT 6;
SELECT id, r FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY r ASC, id LIMIT 6;

-- Every NaN is the same value in a filter
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d = 'NaN' ORDER BY id;
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d = 'NaN' ORDER BY id;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d > 'Infinity' ORDER BY id;
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d > 'Infinity' ORDER BY id;

SET paradedb.enable_aggregate_custom_scan TO on;

-- MAX is NaN, and MIN ignores NaN while another value exists
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t WHERE id @@@ pdb.all();
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t WHERE id @@@ pdb.all();

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'NaN';
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'NaN';

-- An infinity is the MIN and the MAX of a set that holds nothing else
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'Infinity';
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'Infinity';

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = '-Infinity';
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = '-Infinity';

-- A sum that reaches an infinity stays there
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT SUM(d), AVG(d) FROM float_nan_order_t WHERE id @@@ pdb.all() AND d < 4;
SELECT SUM(d), AVG(d) FROM float_nan_order_t WHERE id @@@ pdb.all() AND d < 4;

-- Parity
SET paradedb.enable_aggregate_custom_scan TO off;
SET paradedb.enable_custom_scan TO off;
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC, id LIMIT 5;
SELECT id, d FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY d DESC NULLS LAST, id LIMIT 4;
SELECT id, r FROM float_nan_order_t WHERE id @@@ pdb.all() ORDER BY r ASC, id LIMIT 6;
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d = 'NaN' ORDER BY id;
SELECT id FROM float_nan_order_t WHERE id @@@ pdb.all() AND d > 'Infinity' ORDER BY id;
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t WHERE id @@@ pdb.all();
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'NaN';
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = 'Infinity';
SELECT MAX(d), MIN(d), MAX(r), MIN(r) FROM float_nan_order_t
WHERE id @@@ pdb.all() AND d = '-Infinity';
SELECT SUM(d), AVG(d) FROM float_nan_order_t WHERE id @@@ pdb.all() AND d < 4;

RESET paradedb.enable_custom_scan;
RESET paradedb.enable_aggregate_custom_scan;
RESET max_parallel_workers_per_gather;
DROP TABLE float_nan_order_t;
