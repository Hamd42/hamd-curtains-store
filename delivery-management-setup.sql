-- Hamd Curtains: manual courier and delivery details for orders
-- Run once in Supabase Dashboard > SQL Editor.
-- Optional columns only; existing orders and statuses are preserved.
alter table public.orders
  add column if not exists courier_name text,
  add column if not exists courier_tracking_number text,
  add column if not exists courier_tracking_url text,
  add column if not exists dispatched_at date,
  add column if not exists estimated_delivery_date date,
  add column if not exists delivery_notes text;
notify pgrst, 'reload schema';
