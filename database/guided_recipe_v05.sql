alter table public.product_variants add column recipe uuid[] not null default '{}';
grant select(recipe) on public.product_variants to anon;
create or replace function public.submit_catalog_order(p_slug text,p_body jsonb) returns uuid language plpgsql security invoker set search_path='' as $$
declare s uuid; oid uuid; cid uuid; item jsonb; ch jsonb; p public.products%rowtype; v public.product_variants%rowtype; g public.complement_groups%rowtype; ing public.ingredients%rowtype; qty int; price bigint; total bigint:=0; vol bigint; cap int; n int; layers jsonb; title text; counts jsonb; mode text:=p_body->>'mode'; pay text:=p_body->>'payment';
begin
 if mode is null or mode not in ('pickup','delivery') or pay is null or pay not in ('pix','card','cash') or length(trim(coalesce(p_body->>'name',''))) not between 1 and 100 or length(regexp_replace(coalesce(p_body->>'phone',''),'[^0-9]','','g')) not between 10 and 15 or length(coalesce(p_body->>'address',''))>300 or (mode='delivery' and length(trim(coalesce(p_body->>'address','')))<5) then raise exception 'Invalid customer'; end if;
 if jsonb_typeof(p_body->'items') is distinct from 'array' or jsonb_array_length(p_body->'items') not between 1 and 30 then raise exception 'Invalid cart'; end if;
 select id into s from public.stores where slug=p_slug and menu_published; if not found then raise exception 'Unavailable'; end if;
 insert into public.customers(store_id,name,phone) values(s,trim(p_body->>'name'),p_body->>'phone') returning id into cid;
 insert into public.orders(store_id,customer_id,channel,fulfillment,delivery_address,payment_method) values(s,cid,'online',mode,case when mode='delivery' then p_body->>'address' end,pay) returning id into oid;
 for item in select value from jsonb_array_elements(p_body->'items') loop
 select * into p from public.products where store_id=s and id=(item->>'product_id')::uuid and active; if not found then raise exception 'Invalid product'; end if;
 qty:=(item->>'quantity')::int; if qty is null or qty not between 1 and 99 then raise exception 'Invalid quantity'; end if;
 price:=p.price_cents; cap:=p.capacity_ml; title:=p.name;
 if item->>'variant_id' is not null then select * into v from public.product_variants where store_id=s and product_id=p.id and id=(item->>'variant_id')::uuid and active; if not found then raise exception 'Invalid variant'; end if; price:=v.price_cents; cap:=v.capacity_ml; title:=title||' - '||v.name;
 elsif exists(select 1 from public.product_variants where store_id=s and product_id=p.id and active) then raise exception 'Variant required'; end if;
 if jsonb_typeof(item->'choices') is distinct from 'array' or jsonb_array_length(item->'choices')>40 then raise exception 'Invalid choices'; end if;
 if item->>'variant_id' is not null and cardinality(v.recipe)>0 and v.recipe is distinct from array(select (value->>'group_id')::uuid from jsonb_array_elements(item->'choices') with ordinality as x(value,ord) order by ord) then raise exception 'Invalid recipe sequence'; end if;
 counts:='{}'; layers:='[]'; vol:=0;
 for ch in select value from jsonb_array_elements(item->'choices') loop
 select cg.* into g from public.complement_groups cg join public.product_groups pg on pg.store_id=cg.store_id and pg.group_id=cg.id where cg.store_id=s and pg.product_id=p.id and cg.id=(ch->>'group_id')::uuid and cg.active; if not found then raise exception 'Invalid group'; end if;
 select i.* into ing from public.ingredients i join public.group_ingredients gi on gi.store_id=i.store_id and gi.ingredient_id=i.id where i.store_id=s and gi.group_id=g.id and i.id=(ch->>'ingredient_id')::uuid and i.active; if not found then raise exception 'Invalid ingredient'; end if;
 n:=coalesce((counts->>g.id::text)::int,0)+1; if n>g.max_choices then raise exception 'Group limit'; end if; counts:=jsonb_set(counts,array[g.id::text],to_jsonb(n)); if n>g.free_choices then price:=price+ing.price_cents; end if; if not g.auto_fill then vol:=vol+coalesce(ing.portion_ml,0); end if; layers:=layers||jsonb_build_array(jsonb_build_object('name',ing.name,'group',g.name,'ingredient_id',ing.id));
 end loop;
 for g in select cg.* from public.complement_groups cg join public.product_groups pg on pg.store_id=cg.store_id and pg.group_id=cg.id where cg.store_id=s and pg.product_id=p.id and cg.active loop if coalesce((counts->>g.id::text)::int,0)<g.min_choices then raise exception 'Required group'; end if; end loop;
 if cap is not null and vol+(select coalesce(sum(cg.minimum_base_ml),0) from public.complement_groups cg join public.product_groups pg on pg.store_id=cg.store_id and pg.group_id=cg.id where cg.store_id=s and pg.product_id=p.id and cg.active and cg.auto_fill)>cap then raise exception 'Capacity exceeded'; end if;
 total:=total+price*qty; if total>2147483647 then raise exception 'Total limit'; end if;
 insert into public.order_items(store_id,order_id,product_id,name,quantity,unit_price_cents,layers) values(s,oid,p.id,title,qty,price,layers);
 end loop;
 if total is distinct from (p_body->>'expected_total')::bigint then raise exception 'Price changed'; end if;
 update public.orders set total_cents=total where id=oid and store_id=s; return oid;
end $$;
revoke all on function public.submit_catalog_order(text,jsonb) from public,anon,authenticated;
grant execute on function public.submit_catalog_order(text,jsonb) to service_role;
