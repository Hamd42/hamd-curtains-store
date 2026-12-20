-- Hamd Curtains: expose safe courier tracking details to customers.
-- Run once in Supabase SQL Editor after delivery-management-setup.sql.
-- Existing orders and their data are preserved. Lookup still requires both order ID and phone.
drop function if exists public.track_order(uuid, text);

create function public.track_order(p_order_id uuid, p_phone text)
returns table (
  order_id uuid,
  status text,
  created_at timestamptz,
  total numeric,
  items jsonb,
  courier_name text,
  courier_tracking_number text,
  courier_tracking_url text,
  dispatched_at date,
  estimated_delivery_date date
)
language sql
stable
security definer
set search_path = public
as $$
  select
    o.id,
    o.status,
    o.created_at,
    o.total,
    o.items,
    o.courier_name,
    o.courier_tracking_number,
    o.courier_tracking_url,
    o.dispatched_at,
    o.estimated_delivery_date
  from public.orders o
  where o.id = p_order_id
    and regexp_replace(coalesce(o.phone, ''), '[^0-9]', '', 'g')
        = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')
  limit 1;
$$;

revoke all on function public.track_order(uuid, text) from public;
grant execute on function public.track_order(uuid, text) to anon, authenticated;
notify pgrst, 'reload schema';
