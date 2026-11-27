-- +goose Up
-- +goose StatementBegin
alter table accounts add column source_account_id text;
create unique index accounts_connection_source_idx on accounts (connection_id, source_account_id)
    where source_account_id is not null;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
drop index if exists accounts_connection_source_idx;
alter table accounts drop column if exists source_account_id;
-- +goose StatementEnd
