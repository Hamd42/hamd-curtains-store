-- Hamd Curtains: verified delivery and optional customer receipt confirmation.
-- Run this once in Supabase SQL Editor. Existing orders and their data are preserved.
alter table public.orders
  add column if not exists delivered_at timestamptz,
  add column if not exists customer_received_at timestamptz;

create or replace function public.confirm_order_received(p_order_id uuid, p_phone text)
returns boolean language plpgsql security definer set search_path = public
as $$
declare changed_count integer;
begin
  update public.orders o
     set customer_received_at = coalesce(o.customer_received_at, now())
   where o.id = p_order_id and o.status = 'delivered'
     and regexp_replace(coalesce(o.phone, ''), '[^0-9]', '', 'g')
         = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  get diagnostics changed_count = row_count;
  return changed_count > 0;
end;
$$;
revoke all on function public.confirm_order_received(uuid, text) from public;
grant execute on function public.confirm_order_received(uuid, text) to anon, authenticated;

drop function if exists public.track_order(uuid, text);
create function public.track_order(p_order_id uuid, p_phone text)
returns table (
  order_id uuid, status text, created_at timestamptz, total numeric, items jsonb,
  courier_name text, courier_tracking_number text, courier_tracking_url text,
  dispatched_at date, estimated_delivery_date date, delivery_notes text,
  payment_method text, payment_status text, delivered_at timestamptz, customer_received_at timestamptz
)
language sql stable security definer set search_path = public
as $$
  select o.id, o.status, o.created_at, o.total, o.items,
    o.courier_name, o.courier_tracking_number, o.courier_tracking_url,
    o.dispatched_at, o.estimated_delivery_date, o.delivery_notes,
    o.payment_method, o.payment_status, o.delivered_at, o.customer_received_at
  from public.orders o
  where o.id = p_order_id
    and regexp_replace(coalesce(o.phone, ''), '[^0-9]', '', 'g')
        = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')
  limit 1;
$$;
revoke all on function public.track_order(uuid, text) from public;
grant execute on function public.track_order(uuid, text) to anon, authenticated;
notify pgrst, 'reload schema';
