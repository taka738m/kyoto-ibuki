-- Draft trusted checkout binding for isolated test environment.
create table if not exists public.test_checkout_bindings (
 session_id text primary key,
 user_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
alter table public.test_checkout_bindings enable row level security;
revoke all on public.test_checkout_bindings from public,anon,authenticated;
grant select,insert on public.test_checkout_bindings to service_role;
-- Checkout endpoint must persist the Stripe session ID and authenticated user
-- before returning the URL. Webhook must retrieve the session from Stripe,
-- verify test mode, subscription mode, payment state, price and customer,
-- and match this binding before granting test entitlement.
-- This draft does not yet implement the endpoint write or webhook lookup.
