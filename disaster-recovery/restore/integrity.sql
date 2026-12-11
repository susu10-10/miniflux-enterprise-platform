-- integrity.sql — Deterministic row-count and max-ID check for Miniflux.
-- It is run against both the live database (baseline) and a restored database,
-- then compare with `diff` to verify zero data corruption or missing rows.

SELECT 'users'          AS metric, COUNT(*)::bigint             AS value FROM users
UNION ALL
SELECT 'feeds'          AS metric, COUNT(*)::bigint             AS value FROM feeds
UNION ALL
SELECT 'categories'     AS metric, COUNT(*)::bigint             AS value FROM categories
UNION ALL
SELECT 'entries'        AS metric, COUNT(*)::bigint             AS value FROM entries
UNION ALL
SELECT 'entries_max_id' AS metric, COALESCE(MAX(id), 0)::bigint AS value FROM entries
ORDER BY metric;
