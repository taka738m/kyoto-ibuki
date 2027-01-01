-- Draft superseding atomic-test-membership.sql: isolated test table only.
-- Requires isolated-test-memberships.sql and stripe_test_events table.
create or replace function public.apply_isolated_test_membership(
 p_event_id text,p_user_id uuid,p_customer_id text,p_subscription_id text,
 p_status text,p_period_end timestamptz
) returns boolean language plpgsql security invoker set search_path=''
as $$
begin
 if p_event_id is null or p_user_id is null or p_customer_id is null or p_subscription_id is null or p_period_end is null then
 raise exception 'Missing event fields'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text,0));
 insert into public.stripe_test_events(event_id) values(p_event_id) on conflict do nothing;
 if not found then return false; end if;
 insert into public.test_memberships(user_id,stripe_customer_id,stripe_subscription_id,status,current_period_end)
 values(p_user_id,p_customer_id,p_subscription_id,p_status,p_period_end)
 on conflict(user_id) do update set status=excluded.status,current_period_end=excluded.current_period_end,updated_at=now()
 where public.test_memberships.stripe_customer_id=excluded.stripe_customer_id
 and public.test_memberships.stripe_subscription_id=excluded.stripe_subscription_id;
 if not found then raise exception 'Subscription binding conflict'; end if;
 return true;
end;
$$;
revoke all on function public.apply_isolated_test_membership(text,uuid,text,text,text,timestamptz) from public,anon,authenticated;
grant execute on function public.apply_isolated_test_membership(text,uuid,text,text,text,timestamptz) to service_role;
-- Transaction lock serializes writes only; caller still needs stale snapshot protection
-- and trusted checkout binding before this function is safe to deploy.
