-- Open the Query Tool on the swiftmargin database first.
-- A schema is a namespace that keeps these source tables together.
CREATE SCHEMA IF NOT EXISTS raw;

-- Match the file's column order. Text preserves the leading zero in S01.
-- A primary key rejects missing or repeated store IDs.
CREATE TABLE IF NOT EXISTS raw.stores (
    store_id TEXT PRIMARY KEY,
    area     TEXT NOT NULL,
    city     TEXT NOT NULL
);

-- Before the first import the count should be 0. If it is 12, run the checks
-- in 02_check_stores.sql instead of importing the CSV again.
SELECT current_database() AS database_name, COUNT(*) AS loaded_stores
FROM raw.stores;
