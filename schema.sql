-- ArtDuit: skema database Supabase. Jalankan sekali di SQL Editor.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar text not null default 'm' check (avatar in ('m','f')),
  created_at timestamptz not null default now()
);

create table if not exists public.wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  type text not null check (type in ('bank','ewallet','cash')),
  brand text,
  initial_balance bigint not null default 0 check (initial_balance >= 0),
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  wallet_id uuid not null references public.wallets(id) on delete restrict,
  type text not null check (type in ('income','expense')),
  amount bigint not null check (amount > 0),
  description text not null check (char_length(description) between 1 and 120),
  category text,
  transaction_date date not null,
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);
create index if not exists tx_user_date on public.transactions (user_id, transaction_date desc);
create index if not exists tx_wallet on public.transactions (wallet_id);

create or replace function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
drop trigger if exists tx_touch on public.transactions;
create trigger tx_touch before update on public.transactions
  for each row execute function public.touch_updated_at();

-- Profil otomatis saat pengguna mendaftar
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, split_part(new.email, '@', 1)) on conflict do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Saldo selalu dihitung database: saldo awal + pemasukan - pengeluaran
create or replace view public.wallet_balances with (security_invoker = true) as
select w.id, w.user_id, w.name, w.type, w.initial_balance,
  coalesce(sum(t.amount) filter (where t.type = 'income'), 0) as total_income,
  coalesce(sum(t.amount) filter (where t.type = 'expense'), 0) as total_expense,
  w.initial_balance
    + coalesce(sum(t.amount) filter (where t.type = 'income'), 0)
    - coalesce(sum(t.amount) filter (where t.type = 'expense'), 0) as current_balance
from public.wallets w
left join public.transactions t on t.wallet_id = w.id
group by w.id;

-- Keamanan: setiap pengguna hanya bisa melihat dan mengubah datanya sendiri
alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.transactions enable row level security;

drop policy if exists profiles_own on public.profiles;
create policy profiles_own on public.profiles for all to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists wallets_own on public.wallets;
create policy wallets_own on public.wallets for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists tx_own on public.transactions;
create policy tx_own on public.transactions for all to authenticated
  using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and exists (select 1 from public.wallets w where w.id = wallet_id and w.user_id = auth.uid())
  );

revoke all on public.profiles, public.wallets, public.transactions, public.wallet_balances from anon;
grant select, insert, update, delete on public.profiles, public.wallets, public.transactions to authenticated;
grant select on public.wallet_balances to authenticated;
