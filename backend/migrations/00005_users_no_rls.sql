-- +goose Up
-- +goose StatementBegin
-- `users` is how a request *discovers* its household_id in the first place
-- (internal/auth.PostgresUserResolver looks up a row by firebase_uid/email
-- before anything else runs) — RLS on this table is a chicken-and-egg
-- problem: current_setting('app.household_id') can't be set yet because we
-- don't know it until this exact query returns. Every other table stays
-- RLS-protected; the only thing this exposes cross-household is the
-- identity directory itself (name/email), which nothing queries in bulk —
-- every other query that reads `users` already filters by household_id
-- explicitly in its WHERE clause on top of RLS, belt-and-suspenders style.
drop policy if exists household_isolation on users;
alter table users disable row level security;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
alter table users enable row level security;
create policy household_isolation on users
    using (household_id::text = current_setting('app.household_id', true));
-- +goose StatementEnd
