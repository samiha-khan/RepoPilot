-- Creates the database the tests run against. The docker image runs *.sql files
-- with psql, so no executable script is needed. The test fixtures only reset
-- a database whose name ends in _test.
SELECT 'CREATE DATABASE repopilot_test'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'repopilot_test')
\gexec
