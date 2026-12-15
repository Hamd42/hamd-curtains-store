-- Hamd Curtains Sahiwal: admin-managed delivery charges
-- Run once in Supabase Dashboard > SQL Editor > New query.

create table if not exists public.store_settings (
  setting_key text primary key,
  delivery_fee numeric(12,2) not null default 0 check (delivery_fee >= 0 and delivery_fee <= 100000),
  updated_at timestamptz not null default now()
);

insert into public.store_settings (setting_key, delivery_fee)
values ('delivery', 0)
on conflict (setting_key) do nothing;

alter table public.store_settings enable row level security;

drop policy if exists "Public can read delivery charge" on public.store_settings;
create policy "Public can read delivery charge"
on public.store_settings for select to anon, authenticated
using (setting_key = 'delivery');

drop policy if exists "Shop admin can insert delivery charge" on public.store_settings;
create policy "Shop admin can insert delivery charge"
on public.store_settings for insert to authenticated
with check (setting_key = 'delivery' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can update delivery charge" on public.store_settings;
create policy "Shop admin can update delivery charge"
on public.store_settings for update to authenticated
using (setting_key = 'delivery' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com')
with check (setting_key = 'delivery' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

grant select on public.store_settings to anon, authenticated;
grant insert, update on public.store_settings to authenticated;

alter table public.orders
  add column if not exists subtotal numeric(12,2),
  add column if not exists delivery_fee numeric(12,2) not null default 0;

update public.orders set subtotal = total where subtotal is null;
alter table public.orders alter column subtotal set not null;

-- Replace the checkout function so the delivery fee is calculated server-side.
-- Stock checks, variant checks, and JazzCash reference validation are preserved.
create or replace function public.place_customer_order(
  p_customer_name text,
  p_phone text,
  p_address text,
  p_city text,
  p_payment_method text,
  p_notes text,
  p_items jsonb,
  p_payment_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_item record;
  v_product public.products%rowtype;
  v_items jsonb := '[]'::jsonb;
  v_total numeric(12,2) := 0;
  v_delivery_fee numeric(12,2) := 0;
  v_order_id uuid;
  v_qty integer;
  v_variant jsonb;
  v_new_variants jsonb;
  v_variant_id text;
  v_variant_color text;
  v_variant_images jsonb;
  v_unit_price numeric(12,2);
  v_line_image text;
  v_payment_reference text := nullif(trim(coalesce(p_payment_reference,'')), '');
begin
  if coalesce(trim(p_customer_name),'') = '' or coalesce(trim(p_phone),'') = ''
     or coalesce(trim(p_address),'') = '' or coalesce(trim(p_city),'') = '' then
    raise exception 'Please complete all required delivery details.';
  end if;
  if p_payment_method not in ('Cash on Delivery','JazzCash','Easypaisa','Bank Transfer') then
    raise exception 'Invalid payment method.';
  end if;
  if p_payment_method = 'JazzCash' and (v_payment_reference is null or length(v_payment_reference) < 6 or length(v_payment_reference) > 64) then
    raise exception 'Enter a valid JazzCash transaction reference (6–64 characters).';
  end if;
  if p_payment_method <> 'JazzCash' and v_payment_reference is not null then
    raise exception 'A JazzCash reference can only be submitted for JazzCash payment.';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Your cart is empty.';
  end if;

  -- Lock product rows in stable order so concurrent checkouts cannot oversell.
  for v_item in
    select (item->>'product_id')::uuid as product_id,
           coalesce(item->>'variant_id','') as variant_id,
           sum((item->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items) as t(item)
    group by (item->>'product_id')::uuid, coalesce(item->>'variant_id','')
    order by (item->>'product_id')::uuid, coalesce(item->>'variant_id','')
  loop
    v_qty := v_item.quantity;
    if v_qty is null or v_qty < 1 then raise exception 'Invalid product quantity.'; end if;

    select * into v_product
    from public.products
    where id = v_item.product_id and is_active = true
    for update;
    if not found then
      raise exception 'A product in your cart is no longer available. Please refresh the shop.';
    end if;

    v_variant_id := nullif(v_item.variant_id,'');
    v_variant_color := null;
    v_variant_images := '[]'::jsonb;
    v_line_image := v_product.image_url;
    v_unit_price := v_product.price;

    if v_variant_id is not null then
      select value into v_variant
      from jsonb_array_elements(coalesce(v_product.variants,'[]'::jsonb))
      where value->>'id' = v_variant_id;
      if v_variant is null then
        raise exception 'The selected colour for "%" is no longer available. Please refresh the product.', v_product.name;
      end if;
      if coalesce((v_variant->>'stock')::integer,0) < v_qty then
        raise exception 'Not enough stock for "%" in colour "%". Only % item(s) remain.',
          v_product.name, coalesce(v_variant->>'color','selected colour'), coalesce((v_variant->>'stock')::integer,0);
      end if;
      v_variant_color := v_variant->>'color';
      v_variant_images := coalesce(v_variant->'images','[]'::jsonb);
      v_line_image := coalesce(v_variant_images->>0,v_product.image_url);
      v_new_variants := (
        select jsonb_agg(
          case when value->>'id'=v_variant_id
            then jsonb_set(value,'{stock}',to_jsonb(coalesce((value->>'stock')::integer,0)-v_qty),true)
            else value end
        )
        from jsonb_array_elements(coalesce(v_product.variants,'[]'::jsonb))
      );
      update public.products
      set variants=coalesce(v_new_variants,'[]'::jsonb),
          stock=coalesce((select sum(coalesce((value->>'stock')::integer,0)) from jsonb_array_elements(coalesce(v_new_variants,'[]'::jsonb))),0)
      where id=v_product.id;
    else
      if jsonb_array_length(coalesce(v_product.variants,'[]'::jsonb)) > 0 then
        raise exception 'Please select a colour for "%".', v_product.name;
      end if;
      if coalesce(v_product.stock,0) < v_qty then
        raise exception 'Not enough stock for "%". Only % item(s) remain.',
          v_product.name, coalesce(v_product.stock,0);
      end if;
      update public.products set stock=stock-v_qty where id=v_product.id;
    end if;

    v_total := v_total + (v_unit_price * v_qty);
    v_items := v_items || jsonb_build_array(jsonb_build_object(
      'product_id',v_product.id,
      'variant_id',v_variant_id,
      'name',v_product.name,
      'color',v_variant_color,
      'quantity',v_qty,
      'unit_price',v_unit_price,
      'image_url',v_line_image
    ));
  end loop;

  select coalesce(delivery_fee,0) into v_delivery_fee
  from public.store_settings where setting_key='delivery';
  v_delivery_fee := coalesce(v_delivery_fee,0);
  v_total := v_total + v_delivery_fee;

  insert into public.orders
    (customer_name,phone,address,city,payment_method,notes,items,subtotal,delivery_fee,total,status,payment_reference,payment_status)
  values
    (trim(p_customer_name),trim(p_phone),trim(p_address),trim(p_city),
     p_payment_method,nullif(trim(coalesce(p_notes,'')),''),v_items,v_total-v_delivery_fee,v_delivery_fee,v_total,'new',v_payment_reference,
     case when p_payment_method = 'JazzCash' then 'pending' else 'not_required' end)
  returning id into v_order_id;

  return jsonb_build_object('id',v_order_id,'items',v_items,'subtotal',v_total-v_delivery_fee,'delivery_fee',v_delivery_fee,'total',v_total);
end;
$$;


revoke all on function public.place_customer_order(text,text,text,text,text,text,jsonb) from public, anon, authenticated;
revoke all on function public.place_customer_order(text,text,text,text,text,text,jsonb,text) from public;
grant execute on function public.place_customer_order(text,text,text,text,text,text,jsonb,text) to anon, authenticated;
notify pgrst, 'reload schema';
