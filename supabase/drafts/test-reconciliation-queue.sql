-- Draft queue for subscription reconciliation; no entitlement granted here.
create table if not exists public.test_reconciliation_queue (
 subscription_id text primary key,
 generation bigint not null default 1,
 requested_at timestamptz not null default now()
);
alter table public.test_reconciliation_queue enable row level security;
revoke all on public.test_reconciliation_queue from public,anon,authenticated;
grant select,insert,update,delete on public.test_reconciliation_queue to service_role;
create or replace function public.enqueue_test_reconciliation(p_subscription_id text)
returns void language sql security invoker set search_path=''
as $$
 insert into public.test_reconciliation_queue(subscription_id) values(p_subscription_id)
 on conflict(subscription_id) do update set generation=public.test_reconciliation_queue.generation+1,requested_at=now();
$$;
revoke all on function public.enqueue_test_reconciliation(text) from public,anon,authenticated;
grant execute on function public.enqueue_test_reconciliation(text) to service_role;
-- Worker must read generation, retrieve current Stripe state, verify trusted binding,
-- then compare generation and apply membership atomically. Never acknowledge
-- a notification until durable enqueue succeeds. Worker not yet implemented.
