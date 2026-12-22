-- Run each SELECT separately to see its output in pgAdmin.
-- Expected 12 rows, 12 unique IDs, 3 cities, 0 blank fields.
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT store_id) AS unique_stores,
       COUNT(DISTINCT city) AS cities,
       COUNT(*) FILTER (WHERE trim(store_id) = '' OR trim(area) = ''
                        OR trim(city) = '') AS blank_rows
FROM raw.stores;

-- Expect Mumbai 4, Navi Mumbai 4 and Pune 4.
SELECT city, COUNT(*) AS store_count
FROM raw.stores
GROUP BY city
ORDER BY city;

-- Quick spot check. S01 should be Andheri and S07 should be Kharghar.
SELECT * FROM raw.stores WHERE store_id IN ('S01','S07') ORDER BY store_id;
