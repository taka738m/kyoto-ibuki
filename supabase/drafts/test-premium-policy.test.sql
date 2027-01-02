-- Run only on an isolated test database after reviewing and applying the test schema.
-- No customer data or production membership changes.
begin;
do $$
declare n integer;
begin
 select count(*) into n from (values
 ('active',now()+interval '1 day',true),
 ('trialing',now()+interval '1 day',true),
 ('active',now()-interval '1 second',false),
 ('active',now(),false),
 ('past_due',now()+interval '1 day',false),
 ('unpaid',now()+interval '1 day',false),
 ('canceled',now()+interval '1 day',false),
 ('incomplete',now()+interval '1 day',false),
 ('incomplete_expired',now()+interval '1 day',false),
 ('paused',now()+interval '1 day',false)
 ) as t(status,period_end,expected)
 where (status in ('active','trialing') and period_end>now()) is distinct from expected;
 if n<>0 then raise exception 'Eligibility policy mismatch'; end if;
 if pg_catalog.has_function_privilege('anon','public.my_test_premium_status()','EXECUTE') then raise exception 'Anonymous RPC access'; end if;
 if not pg_catalog.has_function_privilege('authenticated','public.my_test_premium_status()','EXECUTE') then raise exception 'Missing authenticated RPC access'; end if;
 if pg_catalog.has_table_privilege('authenticated','public.test_memberships','UPDATE') then raise exception 'Client can modify membership'; end if;
 if pg_catalog.has_table_privilege('authenticated','public.test_memberships','SELECT') then raise exception 'Client can read membership table'; end if;
end $$;
rollback;
-- These checks cover the eligibility expression and privileges, not actual RPC
-- identity isolation or Stripe lifecycle behavior. All execution still pending.
