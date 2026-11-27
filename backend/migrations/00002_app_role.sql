-- +goose Up
-- +goose StatementBegin
-- Postgres exempts a table's OWNER from its own RLS policies by default —
-- the `prumo` role that runs migrations (and therefore owns every table)
-- was silently bypassing the household_isolation policies added in
-- 00001_core_schema.sql. cmd/api must run as a role that is NOT the owner
-- for RLS to actually apply; cmd/worker and cmd/cron keep using the owner
-- role on purpose, since they legitimately operate across households (the
-- cron fans out a sync job for every connection, the worker processes jobs
-- for any connection) — RLS is an API-layer guarantee, not a database-wide
-- one.
do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'prumo_app') then
        create role prumo_app login password 'prumo_app_dev_only';
    end if;
end $$;
-- +goose StatementEnd

-- +goose StatementBegin
grant usage on schema public to prumo_app;
grant select, insert, update, delete on all tables in schema public to prumo_app;
alter default privileges in schema public
    grant select, insert, update, delete on tables to prumo_app;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
revoke all privileges on all tables in schema public from prumo_app;
alter default privileges in schema public
    revoke select, insert, update, delete on tables from prumo_app;
drop role if exists prumo_app;
-- +goose StatementEnd
