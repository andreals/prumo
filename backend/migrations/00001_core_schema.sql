-- +goose Up
-- +goose StatementBegin
create extension if not exists pgcrypto;
-- +goose StatementEnd

-- +goose StatementBegin
create table households (
    id uuid primary key default gen_random_uuid(),
    name text not null,
    created_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table users (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    firebase_uid text not null unique,
    email text not null unique,
    role text not null default 'member',
    created_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table connections (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    user_id uuid not null references users(id) on delete cascade,
    provider text not null check (provider in ('pluggy', 'file', 'manual')),
    pluggy_item_id text,
    status text not null default 'ok' check (status in ('ok', 'expired', 'error')),
    credentials_encrypted bytea,
    last_synced_at timestamptz,
    created_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table accounts (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    connection_id uuid not null references connections(id) on delete cascade,
    type text not null check (type in ('checking', 'savings', 'credit_card')),
    institution text not null,
    name text not null,
    balance_cents bigint not null default 0,
    is_private boolean not null default false,
    created_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table credit_cards (
    account_id uuid primary key references accounts(id) on delete cascade,
    household_id uuid not null references households(id) on delete cascade,
    limit_cents bigint not null default 0,
    closing_day smallint not null check (closing_day between 1 and 31),
    due_day smallint not null check (due_day between 1 and 31),
    brand text
);
-- +goose StatementEnd

-- +goose StatementBegin
create table bills (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    card_id uuid not null references credit_cards(account_id) on delete cascade,
    ref_month date not null,
    closing_date date not null,
    due_date date not null,
    total_cents bigint not null default 0,
    status text not null default 'open' check (status in ('open', 'closed', 'paid')),
    unique (card_id, ref_month)
);
-- +goose StatementEnd

-- +goose StatementBegin
create table categories (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    parent_id uuid references categories(id) on delete set null,
    name text not null,
    icon text,
    kind text not null check (kind in ('expense', 'income', 'transfer'))
);
-- +goose StatementEnd

-- +goose StatementBegin
create table merchants (
    id uuid primary key default gen_random_uuid(),
    name text not null,
    normalized_key text not null unique,
    default_category_id uuid references categories(id) on delete set null
);
-- +goose StatementEnd

-- +goose StatementBegin
create table rules (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    match_type text not null check (match_type in ('merchant', 'regex', 'amount_range')),
    match_value jsonb not null,
    category_id uuid not null references categories(id) on delete cascade,
    priority int not null default 100,
    created_from text not null default 'manual' check (created_from in ('manual', 'learned')),
    created_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table transactions (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    account_id uuid not null references accounts(id) on delete cascade,
    bill_id uuid references bills(id) on delete set null,
    source text not null check (source in ('pluggy', 'file', 'manual')),
    source_tx_id text,
    dedup_hash text not null,
    date date not null,
    amount_cents bigint not null,
    description_raw text not null,
    description_clean text,
    merchant_id uuid references merchants(id) on delete set null,
    category_id uuid references categories(id) on delete set null,
    category_method text check (category_method in ('rule', 'merchant', 'provider', 'llm', 'manual')),
    category_confidence numeric(3,2),
    status text not null default 'posted' check (status in ('pending', 'posted', 'projected')),
    installment_n smallint,
    installment_total smallint,
    needs_review boolean not null default false,
    is_transfer boolean not null default false,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (account_id, source, source_tx_id)
);
create index transactions_dedup_hash_idx on transactions (account_id, dedup_hash);
create index transactions_household_date_idx on transactions (household_id, date desc);
-- +goose StatementEnd

-- +goose StatementBegin
create table budgets (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references households(id) on delete cascade,
    category_id uuid not null references categories(id) on delete cascade,
    month date not null,
    limit_cents bigint not null,
    unique (household_id, category_id, month)
);
-- +goose StatementEnd

-- +goose StatementBegin
create table budget_spend (
    budget_id uuid primary key references budgets(id) on delete cascade,
    spent_cents bigint not null default 0,
    updated_at timestamptz not null default now()
);
-- +goose StatementEnd

-- +goose StatementBegin
create table processed_events (
    event_id uuid primary key,
    processed_at timestamptz not null default now()
);
-- +goose StatementEnd

-- Row Level Security: every household-scoped table is only visible when
-- app.household_id (set per-transaction by internal/db.WithHousehold) matches.
-- +goose StatementBegin
do $$
declare
    t text;
begin
    foreach t in array array[
        'users', 'connections', 'accounts', 'credit_cards', 'bills',
        'categories', 'rules', 'transactions', 'budgets'
    ]
    loop
        execute format('alter table %I enable row level security', t);
        execute format(
            'create policy household_isolation on %I using (household_id::text = current_setting(''app.household_id'', true))',
            t
        );
    end loop;
end $$;
-- +goose StatementEnd

-- budget_spend has no household_id column directly; scope it via its budget.
-- +goose StatementBegin
alter table budget_spend enable row level security;
create policy household_isolation on budget_spend
    using (
        budget_id in (select id from budgets where household_id::text = current_setting('app.household_id', true))
    );
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
drop table if exists budget_spend;
drop table if exists budgets;
drop table if exists transactions;
drop table if exists rules;
drop table if exists merchants;
drop table if exists categories;
drop table if exists bills;
drop table if exists credit_cards;
drop table if exists accounts;
drop table if exists connections;
drop table if exists users;
drop table if exists households;
drop table if exists processed_events;
-- +goose StatementEnd
