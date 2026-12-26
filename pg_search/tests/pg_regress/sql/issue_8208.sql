\i common/common_setup.sql

-- `NOT (path <@ ...)` is NULL where `path` is NULL.
CREATE EXTENSION IF NOT EXISTS ltree;

CREATE TABLE issue_8208 (id INT PRIMARY KEY, body TEXT, path LTREE);
INSERT INTO issue_8208 VALUES
    (1, 'apple', 'Top.Science'),
    (2, 'apple', 'Other'),
    (3, 'apple', NULL),
    (4, 'apple', ''),
    (5, 'banana', 'Other');
CREATE INDEX issue_8208_idx ON issue_8208 USING paradedb (id, body, path);

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id, pdb.score(id) FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top') ORDER BY id;
SELECT id, pdb.score(id) FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top') ORDER BY id;

EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT count(*) FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top');
SELECT count(*) FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top');

-- `id < 3` is false for row 3, so the NULL path doesn't exclude it.
EXPLAIN (COSTS OFF, VERBOSE, TIMING OFF)
SELECT id FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top' AND id < 3) ORDER BY id;
SELECT id FROM issue_8208 WHERE body @@@ 'apple' AND NOT (path <@ 'Top' AND id < 3) ORDER BY id;

DROP TABLE issue_8208;

\i common/common_cleanup.sql
