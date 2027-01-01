-- Test membership event ledger. Apply only after reviewing existing schema.
create table if not exists public.stripe_test_events (
 event_id text primary key,
 received_at timestamptz not null default now()
);
alter table public.stripe_test_events enable row level security;
revoke all on public.stripe_test_events from anon, authenticated;
grant select, insert on public.stripe_test_events to service_role;

-- Read only the signed-in user's entitlement; never trust checkout redirect.
create or replace function public.my_premium_status()
returns boolean language sql stable security definer set search_path = ''
as $$
 select exists (
   select 1 from public.memberships m
   where m.user_id = auth.uid()
     and m.status in ('active','trialing')
     and m.current_period_end > now()
 );
$$;
revoke all on function public.my_premium_status() from public, anon;
grant execute on function public.my_premium_status() to authenticated;
