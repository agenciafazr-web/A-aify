create table public.platform_admins(user_id uuid primary key references auth.users(id) on delete cascade, created_at timestamptz not null default now());
alter table public.platform_admins enable row level security;
revoke all on public.platform_admins from anon,authenticated;
grant select on public.platform_admins to authenticated;
create policy read_own_admin on public.platform_admins for select to authenticated using(user_id=(select auth.uid()));
create policy platform_admin_read_stores on public.stores for select to authenticated using(exists(select 1 from public.platform_admins a where a.user_id=(select auth.uid())));