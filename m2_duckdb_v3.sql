.open 'C:/duck_work/test.duckdb'

PRAGMA profiling_mode = 'detailed';
PRAGMA enable_profiling = 'json';

-- ===== CSV as a view =====
DROP VIEW IF EXISTS csv_data;
CREATE VIEW csv_data AS
SELECT *
FROM read_csv_auto('C:/Users/Kevin Bell/Downloads/duckdb_cli-windows-amd64/test_data.csv.gz');

-- A) CSV: select all rows
PRAGMA profiling_output = 'C:/duck_work/prof_A.json';
SELECT * FROM csv_data;

-- B) CSV: count all rows
PRAGMA profiling_output = 'C:/duck_work/prof_B.json';
SELECT COUNT(*) AS total_rows_csv FROM csv_data;

-- C) CSV: count Chrome
PRAGMA profiling_output = 'C:/duck_work/prof_C.json';
SELECT COUNT(*) AS chrome_rows_csv FROM csv_data WHERE browserUsed = 'Chrome';

-- ===== Create native table =====
DROP TABLE IF EXISTS native_data;
CREATE TABLE native_data AS
SELECT *
FROM read_csv_auto('C:/Users/Kevin Bell/Downloads/duckdb_cli-windows-amd64/test_data.csv.gz');

-- D) TABLE: select all rows
PRAGMA profiling_output = 'C:/duck_work/prof_D.json';
SELECT * FROM native_data;

-- E) TABLE: count all rows
PRAGMA profiling_output = 'C:/duck_work/prof_E.json';
SELECT COUNT(*) AS total_rows_table FROM native_data;

-- F) TABLE: count Chrome
PRAGMA profiling_output = 'C:/duck_work/prof_F.json';
SELECT COUNT(*) AS chrome_rows_table FROM native_data WHERE browserUsed = 'Chrome';

PRAGMA disable_profiling;