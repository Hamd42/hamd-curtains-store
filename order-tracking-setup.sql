-- Run in Supabase SQL Editor to return order items to the separate customer order page.
-- Lookup still requires BOTH the order UUID and the checkout phone number.
drop function if exists public.track_order(uuid, text);
create function public.track_order(p_order_id uuid, p_phone text)
returns table (order_id uuid, status text, created_at timestamptz, total numeric, items jsonb)
language sql stable security definer set search_path = public
as $$
  select o.id, o.status, o.created_at, o.total, o.items
  from public.orders o
  where o.id = p_order_id
    and regexp_replace(coalesce(o.phone, ''), '[^0-9]', '', 'g')
        = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')
  limit 1;
$$;
revoke all on function public.track_order(uuid, text) from public;
grant execute on function public.track_order(uuid, text) to anon, authenticated;
