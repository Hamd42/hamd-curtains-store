-- Hamd Curtains Sahiwal: safely restore inventory when an order is cancelled.
-- Run once in Supabase Dashboard > SQL Editor > New query.
-- A stock restoration happens only on the first transition into "cancelled".
-- Cancelled orders cannot be reopened, preventing accidental double-restoration.

create or replace function public.prevent_reopening_cancelled_order()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.status = 'cancelled' and new.status <> 'cancelled' then
    raise exception 'A cancelled order cannot be reopened. Create a new order instead.';
  end if;
  return new;
end;
$$;

create or replace function public.restore_stock_for_cancelled_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_item jsonb;
  v_product_id uuid;
  v_variant_id text;
  v_quantity integer;
  v_new_variants jsonb;
begin
  if old.status is distinct from new.status and new.status = 'cancelled' then
    for v_item in
      select value
      from jsonb_array_elements(coalesce(new.items, '[]'::jsonb))
    loop
      v_product_id := nullif(v_item->>'product_id', '')::uuid;
      v_variant_id := nullif(v_item->>'variant_id', '');
      v_quantity := coalesce((v_item->>'quantity')::integer, 0);

      if v_product_id is null or v_quantity < 1 then
        continue;
      end if;

      if v_variant_id is not null then
        select jsonb_agg(
          case
            when element->>'id' = v_variant_id then
              jsonb_set(
                element,
                '{stock}',
                to_jsonb(coalesce((element->>'stock')::integer, 0) + v_quantity),
                true
              )
            else element
          end
          order by ordinal
        )
        into v_new_variants
        from jsonb_array_elements(coalesce(
          (select p.variants from public.products p where p.id = v_product_id),
          '[]'::jsonb
        )) with ordinality as variant_rows(element, ordinal);

        if v_new_variants is not null and exists (
          select 1
          from jsonb_array_elements(v_new_variants) as restored(element)
          where element->>'id' = v_variant_id
        ) then
          update public.products
          set variants = v_new_variants,
              stock = (
                select coalesce(sum(coalesce((element->>'stock')::integer, 0)), 0)
                from jsonb_array_elements(v_new_variants) as restored(element)
              )
          where id = v_product_id;
        end if;
      else
        update public.products
        set stock = coalesce(stock, 0) + v_quantity
        where id = v_product_id;
      end if;
    end loop;
  end if;

  return new;
end;
$$;

drop trigger if exists prevent_reopening_cancelled_order on public.orders;
create trigger prevent_reopening_cancelled_order
before update of status on public.orders
for each row
execute function public.prevent_reopening_cancelled_order();

drop trigger if exists restore_stock_after_order_cancellation on public.orders;
create trigger restore_stock_after_order_cancellation
after update of status on public.orders
for each row
execute function public.restore_stock_for_cancelled_order();

-- Trigger functions are not intended to be called directly by browser clients.
revoke all on function public.prevent_reopening_cancelled_order() from public, anon, authenticated;
revoke all on function public.restore_stock_for_cancelled_order() from public, anon, authenticated;

notify pgrst, 'reload schema';
