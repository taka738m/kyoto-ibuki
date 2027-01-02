-- Test environment only. Apply after checkout bindings and reconciliation queue.
create table if not exists public.test_subscription_bindings (
 subscription_id text primary key,
 session_id text not null unique references public.test_checkout_bindings(session_id),
 customer_id text not null,
 created_at timestamptz not null default now()
);
alter table public.test_subscription_bindings enable row level security;
revoke all on public.test_subscription_bindings from public,anon,authenticated;
grant select,insert on public.test_subscription_bindings to service_role;
create or replace function public.bind_and_enqueue_test_subscription(
 p_session_id text,p_user_id uuid,p_subscription_id text,p_customer_id text
) returns void language plpgsql security invoker set search_path=''
as $$
begin
 if not exists(select 1 from public.test_checkout_bindings where session_id=p_session_id and user_id=p_user_id) then
   raise exception 'Checkout binding mismatch';
 end if;
 insert into public.test_subscription_bindings(subscription_id,session_id,customer_id)
 values(p_subscription_id,p_session_id,p_customer_id)
 on conflict(subscription_id) do nothing;
 if not exists(select 1 from public.test_subscription_bindings where subscription_id=p_subscription_id and session_id=p_session_id and customer_id=p_customer_id) then
   raise exception 'Subscription binding mismatch';
 end if;
 perform public.enqueue_test_reconciliation(p_subscription_id);
end;
$$;
revoke all on function public.bind_and_enqueue_test_subscription(text,uuid,text,text) from public,anon,authenticated;
grant execute on function public.bind_and_enqueue_test_subscription(text,uuid,text,text) to service_role;
-- Caller must verify signed Stripe event, test mode, paid session, price and user.
-- Draft only: no deployment or entitlement changes.
