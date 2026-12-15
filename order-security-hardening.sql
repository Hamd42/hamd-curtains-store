-- Hamd Curtains Sahiwal: restrict order creation to the validated checkout RPC
-- Run once in Supabase Dashboard > SQL Editor.
-- The checkout RPC place_customer_order() is SECURITY DEFINER and remains executable
-- by anon/authenticated. Customers and browsers must not insert directly into orders.

drop policy if exists "Customers can submit orders" on public.orders;
revoke insert on table public.orders from anon, authenticated;

notify pgrst, 'reload schema';
