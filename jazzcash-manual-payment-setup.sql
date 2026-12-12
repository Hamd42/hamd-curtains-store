-- Hamd Curtains: manual JazzCash transfer references and admin verification
-- Run once in Supabase Dashboard > SQL Editor.

alter table public.orders
  add column if not exists payment_reference text,
  add column if not exists payment_status text not null default 'not_required';

alter table public.orders
  drop constraint if exists orders_payment_status_check;
alter table public.orders
  add constraint orders_payment_status_check
  check (payment_status in ('not_required','pending','verified','rejected'));

-- Customers can submit a reference only for an order whose ID and phone both match.
-- This function never marks a payment as verified.
create or replace function public.submit_jazzcash_payment_reference(
  p_order_id uuid,
  p_phone text,
  p_reference text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_reference text := nullif(trim(coalesce(p_reference,'')),'');
begin
  if v_reference is null or length(v_reference) < 6 or length(v_reference) > 64 then
    raise exception 'Enter a valid JazzCash transaction reference.';
  end if;

  select * into v_order
  from public.orders
  where id = p_order_id
    and regexp_replace(coalesce(phone,''),'[^0-9]','','g')
      = regexp_replace(coalesce(p_phone,''),'[^0-9]','','g')
  for update;

  if not found then
    raise exception 'Order not found. Check the order ID and checkout phone number.';
  end if;
  if v_order.payment_method <> 'JazzCash' then
    raise exception 'This order is not marked for JazzCash payment.';
  end if;
  if v_order.payment_status = 'verified' then
    raise exception 'This payment has already been verified.';
  end if;

  update public.orders
  set payment_reference = v_reference,
      payment_status = 'pending'
  where id = p_order_id;

  return jsonb_build_object('order_id',p_order_id,'payment_status','pending');
end;
$$;

revoke all on function public.submit_jazzcash_payment_reference(uuid,text,text) from public;
grant execute on function public.submit_jazzcash_payment_reference(uuid,text,text) to anon, authenticated;

notify pgrst, 'reload schema';
