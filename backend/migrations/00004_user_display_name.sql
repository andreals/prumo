-- +goose Up
-- +goose StatementBegin
alter table users add column name text;
update users set name = split_part(email, '@', 1) where name is null;
alter table users alter column name set not null;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
alter table users drop column if exists name;
-- +goose StatementEnd
