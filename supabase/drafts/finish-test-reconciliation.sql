-- Draft: compare queue generation and update isolated membership in one transaction.
create or replace function public.finish_test_reconciliation(
 p_generation bigint,p_user_id uuid,p_customer_id text,p_subscription_id text,
 p_status text,p_period_end timestamptz
) returns boolean language plpgsql security invoker set search_path=''
as $$
declare g bigint; done bigint;
begin
 select generation, completed_generation into g, done from public.test_reconciliation_queue
 where subscription_id=p_subscription_id for update;
 if not found or g is distinct from p_generation or done >= g then return false; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text,0));
 insert into public.test_memberships(user_id,stripe_customer_id,stripe_subscription_id,status,current_period_end)
 values(p_user_id,p_customer_id,p_subscription_id,p_status,p_period_end)
 on conflict(user_id) do update set status=excluded.status,current_period_end=excluded.current_period_end,updated_at=now()
 where public.test_memberships.stripe_customer_id=excluded.stripe_customer_id
 and public.test_memberships.stripe_subscription_id=excluded.stripe_subscription_id;
 if not found then raise exception 'Subscription binding conflict'; end if;
 -- Retain generation to prevent ABA reuse; mark completed instead of deleting.
 update public.test_reconciliation_queue set completed_generation=g where subscription_id=p_subscription_id;
 return true;
end;
$$;
-- Apply prerequisite before function execution:
alter table public.test_reconciliation_queue add column if not exists completed_generation bigint not null default 0;
revoke all on function public.finish_test_reconciliation(bigint,uuid,text,text,text,timestamptz) from public,anon,authenticated;
grant execute on function public.finish_test_reconciliation(bigint,uuid,text,text,text,timestamptz) to service_role;
-- Worker must verify trusted checkout binding and retrieve current Stripe state.
-- Pending worker selection: generation > completed_generation.
-- Not tested or deployed.
