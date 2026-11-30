\pset pager off
\set ON_ERROR_STOP off
\echo === 1. Version and settings ===
select version();
show server_encoding;
show timezone;

\echo === 2. Original crash: DST gap (expect 2026-03-08 03:30:00) ===
select '2026-03-08 02:30'::timestamptz at time zone 'America/New_York';

\echo === 3. AT TIME ZONE with named zones ===
select '2026-11-10 10:37:59+00'::timestamptz at time zone 'UTC';
select '2026-11-10 10:37:59+00'::timestamptz at time zone 'EST5EDT';
select '2026-11-10 12:00:00+00'::timestamptz at time zone 'Asia/Tokyo';
select '2026-07-01 12:00:00+00'::timestamptz at time zone 'Europe/London';
select timezone('America/Chicago', '2026-11-10 10:00:00+00'::timestamptz);

\echo === 4. timetz (date.c path) ===
select '12:00+00'::timetz at time zone 'Asia/Tokyo';
select '12:00+00'::timetz at time zone 'Asia/Kolkata';

\echo === 5. DST gap and overlap in session zone ===
set timezone = 'America/New_York';
select '2026-03-08 02:30'::timestamptz;
select '2026-11-01 01:30'::timestamptz;
select generate_series('2026-03-07'::timestamptz, '2026-03-09', '1 day');
select to_char('2026-11-10 11:40:58+01'::timestamptz, 'YYYY-MM-DD HH24:MI:SS TZ OF TZH:TZM');
set timezone = 'Europe/Paris';
select '2026-11-10 10:40:13+00'::timestamptz;
reset timezone;

\echo === 6. Abbreviations and offsets ===
select '2026-07-01 12:00 EST'::timestamptz at time zone 'UTC';
select '2026-07-01 12:00+05:30'::timestamptz at time zone 'UTC';

\echo === 7. Invalid zones (expect 2 errors, no crash) ===
select now() at time zone 'Nowhere/Land';
set timezone = 'Bogus/Zone';

\echo === 8. Zone catalogs ===
select count(*) > 500 as names_ok from pg_timezone_names;
select count(*) > 100 as abbrevs_ok from pg_timezone_abbrevs;
select name, abbrev, utc_offset from pg_timezone_names where name = 'Asia/Kolkata';

\echo === 9. Date and time functions ===
select date_trunc('day', '2026-11-10 10:00:00+00'::timestamptz, 'Asia/Kolkata');
select age(timestamptz '2026-03-09', timestamptz '2026-03-07');
select extract(epoch from '1970-01-02 00:00:00+00'::timestamptz);
select to_timestamp(0) at time zone 'UTC';

\echo === 10. Strings and encoding ===
select upper('abc'), 'a' < 'B', length('abc');
select md5('a');

\echo === 11. Core engine: table, index, update, vacuum ===
create temp table zos_t(id serial primary key, v text);
insert into zos_t(v) select md5(g::text) from generate_series(1,100000) g;
create index on zos_t(v);
select count(*) from zos_t;
update zos_t set v = upper(v) where id % 2 = 0;
select count(*) from zos_t where v = upper(v);
vacuum analyze zos_t;
select pg_size_pretty(pg_total_relation_size('zos_t')) is not null as size_ok;

\echo === DONE ===
