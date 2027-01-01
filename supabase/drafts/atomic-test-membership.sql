-- Draft: atomic test webhook processing. Review existing schema before applying.
create or replace function public.apply_stripe_test_membership(
 p_event_id text, p_user_id uuid, p_customer_id text,
 p_subscription_id text, p_status text, p_period_end timestamptz
) returns boolean language plpgsql security invoker set search_path = ''
as $$
begin
 if p_event_id is null or p_user_id is null or p_customer_id is null or p_subscription_id is null
 or p_status is null or p_status not in ('active','trialing','past_due','unpaid','canceled','incomplete','incomplete_expired','paused') then
 raise exception 'Invalid membership event';
 end if;
 insert into public.stripe_test_events(event_id) values(p_event_id) on conflict do nothing;
 if not found then return false; end if;
 -- Separate test environment only. Never overwrite a different subscription automatically.
 insert into public.memberships(user_id,stripe_customer_id,stripe_subscription_id,status,current_period_end,updated_at)
 values(p_user_id,p_customer_id,p_subscription_id,p_status,p_period_end,now())
 on conflict(user_id) do update set status=excluded.status,current_period_end=excluded.current_period_end,updated_at=now()
 where public.memberships.stripe_customer_id=excluded.stripe_customer_id
 and public.memberships.stripe_subscription_id=excluded.stripe_subscription_id;
 if not found then raise exception 'Subscription binding conflict'; end if;
 return true;
end;
$$;
revoke all on function public.apply_stripe_test_membership(text,uuid,text,text,text,timestamptz) from public,anon,authenticated;
grant execute on function public.apply_stripe_test_membership(text,uuid,text,text,text,timestamptz) to service_role;
-- Pending: serialized current-state reconciliation, replacement subscription policy,
-- and verification that test memberships cannot grant production entitlements.
