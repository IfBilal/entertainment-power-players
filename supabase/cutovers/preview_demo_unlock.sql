-- MANUAL: re-enables the client-preview demo unlock (applied to live DB 2026-12-19).
-- Reverse it before store launch by running week3_paid_entitlement.sql
-- (disables test purchases, revokes activate_preview_plan, restores paid-only is_pro()).
begin;

update public.app_config set test_purchases_enabled = true where id = true;
grant execute on function public.activate_preview_plan(text) to authenticated;

create or replace function public.is_pro()
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select coalesce((
    select subscription.state in ('trial', 'active', 'cancelled')
       and subscription.active_until > now()
    from public.subscription_status as subscription
    where subscription.user_id = (select auth.uid())
  ), false)
  or exists (
    select 1 from public.profile_entitlements pe
    where pe.user_id = (select auth.uid()) and pe.test_pro = true
  );
$$;
revoke all on function public.is_pro() from public, anon;
grant execute on function public.is_pro() to authenticated;

commit;
