-- Isolated test entitlement storage; review before applying to a test project.
create table if not exists public.test_memberships (
 user_id uuid primary key references auth.users(id) on delete cascade,
 stripe_customer_id text not null unique,
 stripe_subscription_id text not null unique,
 status text not null check(status in ('active','trialing','past_due','unpaid','canceled','incomplete','incomplete_expired','paused')),
 current_period_end timestamptz not null,
 updated_at timestamptz not null default now()
);
alter table public.test_memberships enable row level security;
revoke all on public.test_memberships from public, anon, authenticated;
grant select, insert, update on public.test_memberships to service_role;
create or replace function public.my_test_premium_status()
returns boolean language sql stable security definer set search_path=''
as $$
 select exists(select 1 from public.test_memberships
 where user_id=auth.uid() and status in ('active','trialing') and current_period_end>now());
$$;
revoke all on function public.my_test_premium_status() from public,anon;
grant execute on function public.my_test_premium_status() to authenticated;
-- Production access must never consult this table or RPC.
-- Supersedes use of production memberships in earlier test-write drafts.
