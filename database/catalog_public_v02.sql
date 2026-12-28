-- Apply after catalog_v02.sql. Anonymous access is read-only.
grant select(image_url,product_type) on public.products to anon;
grant select on public.product_variants,public.complement_groups,public.group_ingredients,public.product_groups to anon;
create policy published_variants on public.product_variants for select to anon using(active and exists(select 1 from public.products p where p.id=product_id and p.store_id=product_variants.store_id and p.active));
create policy published_groups on public.complement_groups for select to anon using(active and exists(select 1 from public.stores s where s.id=store_id and s.menu_published));
create policy published_group_items on public.group_ingredients for select to anon using(exists(select 1 from public.complement_groups g where g.id=group_id and g.store_id=group_ingredients.store_id and g.active) and exists(select 1 from public.ingredients i where i.id=ingredient_id and i.store_id=group_ingredients.store_id and i.active));
create policy published_product_groups on public.product_groups for select to anon using(exists(select 1 from public.products p where p.id=product_id and p.store_id=product_groups.store_id and p.active) and exists(select 1 from public.complement_groups g where g.id=group_id and g.store_id=product_groups.store_id and g.active));
