-- Hamd Curtains Sahiwal: safe stock deduction during checkout
-- Run once in Supabase > SQL Editor > New query.

create or replace function public.place_customer_order(
  p_customer_name text,
  p_phone text,
  p_address text,
  p_city text,
  p_payment_method text,
  p_notes text,
  p_items jsonb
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
  v_order_id uuid;
  v_qty integer;
begin
  if coalesce(trim(p_customer_name),'') = '' or coalesce(trim(p_phone),'') = ''
     or coalesce(trim(p_address),'') = '' or coalesce(trim(p_city),'') = '' then
    raise exception 'Please complete all required delivery details.';
  end if;
  if p_payment_method not in ('Cash on Delivery','JazzCash','Easypaisa','Bank Transfer') then
    raise exception 'Invalid payment method.';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Your cart is empty.';
  end if;

  -- Lock products in a stable order to prevent overselling during simultaneous checkouts.
  for v_item in
    select (item->>'product_id')::uuid as product_id, sum((item->>'quantity')::integer)::integer as quantity
    from jsonb_array_elements(p_items) as t(item)
    group by (item->>'product_id')::uuid
    order by (item->>'product_id')::uuid
  loop
    v_qty := v_item.quantity;
    if v_qty is null or v_qty < 1 then
      raise exception 'Invalid product quantity.';
    end if;

    select * into v_product
    from public.products
    where id = v_item.product_id and is_active = true
    for update;

    if not found then
      raise exception 'A product in your cart is no longer available. Please refresh the shop.';
    end if;
    if coalesce(v_product.stock,0) < v_qty then
      raise exception 'Not enough stock for "%". Only % item(s) remain. Please update your cart.',
        v_product.name, coalesce(v_product.stock,0);
    end if;

    update public.products set stock = stock - v_qty where id = v_product.id;
    v_total := v_total + (v_product.price * v_qty);
    v_items := v_items || jsonb_build_array(jsonb_build_object(
      'product_id', v_product.id,
      'name', v_product.name,
      'quantity', v_qty,
      'unit_price', v_product.price
    ));
  end loop;

  insert into public.orders
    (customer_name, phone, address, city, payment_method, notes, items, subtotal, total, status)
  values
    (trim(p_customer_name), trim(p_phone), trim(p_address), trim(p_city),
     p_payment_method, nullif(trim(coalesce(p_notes,'')),''), v_items, v_total, v_total, 'new')
  returning id into v_order_id;

  return jsonb_build_object('id', v_order_id, 'items', v_items, 'total', v_total);
end;
$$;

revoke all on function public.place_customer_order(text,text,text,text,text,text,jsonb) from public;
grant execute on function public.place_customer_order(text,text,text,text,text,text,jsonb) to anon, authenticated;


notify pgrst, 'reload schema';
