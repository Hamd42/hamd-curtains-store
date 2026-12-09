-- Hamd Curtains Sahiwal: private customer order tracking lookup
-- Run once in Supabase > SQL Editor > New query.
-- Customers must provide BOTH the order UUID and the phone number used at checkout.
-- Only tracking-safe fields are returned; customer address and other personal details are not exposed.
create or replace function public.track_order(p_order_id uuid, p_phone text)
returns table (order_id uuid, status text, created_at timestamptz, total numeric)
language sql stable security definer set search_path = public
as $$
  select o.id, o.status, o.created_at, o.total
  from public.orders o
  where o.id = p_order_id
    and regexp_replace(coalesce(o.phone, ''), '[^0-9]', '', 'g')
        = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')
  limit 1;
$$;
revoke all on function public.track_order(uuid, text) from public;
grant execute on function public.track_order(uuid, text) to anon, authenticated;
