-- Staged migration: apply only after review and integration tests.
alter table public.products add column image_url text, add column product_type text not null default 'standard' check(product_type in ('standard','custom','combo','traditional'));
create table public.product_variants (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id), product_id uuid not null, name text not null, capacity_ml integer check(capacity_ml>0), price_cents integer not null check(price_cents>=0), active boolean not null default true,
 unique(store_id,id), foreign key(store_id,product_id) references public.products(store_id,id) on delete cascade
);
create table public.complement_groups (
 id uuid primary key default gen_random_uuid(), store_id uuid not null references public.stores(id), name text not null, min_choices integer not null default 0, max_choices integer not null default 3, free_choices integer not null default 0, active boolean not null default true,
 unique(store_id,id), check(min_choices>=0 and max_choices>=min_choices and free_choices between 0 and max_choices)
);
create table public.group_ingredients (
 store_id uuid not null, group_id uuid not null, ingredient_id uuid not null,
 primary key(store_id,group_id,ingredient_id), foreign key(store_id,group_id) references public.complement_groups(store_id,id) on delete cascade, foreign key(store_id,ingredient_id) references public.ingredients(store_id,id) on delete cascade
);
create table public.product_groups (
 store_id uuid not null, product_id uuid not null, group_id uuid not null,
 primary key(store_id,product_id,group_id), foreign key(store_id,product_id) references public.products(store_id,id) on delete cascade, foreign key(store_id,group_id) references public.complement_groups(store_id,id) on delete cascade
);
do $$ declare t text; begin foreach t in array array['product_variants','complement_groups','group_ingredients','product_groups'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon,authenticated',t);
 execute format('grant select,insert,update,delete on public.%I to authenticated',t);
 execute format('create policy owner_access on public.%I for all to authenticated using (exists(select 1 from public.stores s where s.id=store_id and s.owner_id=(select auth.uid()))) with check (exists(select 1 from public.stores s where s.id=store_id and s.owner_id=(select auth.uid())))',t);
 end loop; end $$;
create index variants_product_idx on public.product_variants(store_id,product_id);
create index group_ingredients_ingredient_idx on public.group_ingredients(store_id,ingredient_id);
create index product_groups_group_idx on public.product_groups(store_id,group_id);
