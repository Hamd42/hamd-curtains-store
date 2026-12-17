-- JazzCash payment receipt upload support for Hamd Curtains
-- Run once in Supabase Dashboard > SQL Editor.
-- Creates a private bucket; customers can upload receipts but cannot read them.
-- Only the shop admin account can read receipts and create signed viewing links.

alter table public.orders
  add column if not exists payment_receipt_path text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('payment-receipts', 'payment-receipts', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "Customers can upload JazzCash receipts" on storage.objects;
create policy "Customers can upload JazzCash receipts"
on storage.objects for insert to anon, authenticated
with check (
  bucket_id = 'payment-receipts'
  and name like 'pending/%'
  and (storage.foldername(name))[1] = 'pending'
);

drop policy if exists "Shop admin can view JazzCash receipts" on storage.objects;
create policy "Shop admin can view JazzCash receipts"
on storage.objects for select to authenticated
using (
  bucket_id = 'payment-receipts'
  and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com'
);

create or replace function public.attach_order_payment_receipt(
  p_order_id uuid,
  p_payment_reference text,
  p_receipt_path text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(trim(p_payment_reference),'') !~ '^[0-9]{12}$' then
    raise exception 'JazzCash transaction ID must contain exactly 12 digits.';
  end if;
  if coalesce(p_receipt_path,'') !~ '^pending/[0-9a-fA-F-]{36}\.(jpg|png|webp)$' then
    raise exception 'Invalid payment receipt file path.';
  end if;

  update public.orders
  set payment_receipt_path = p_receipt_path
  where id = p_order_id
    and lower(trim(coalesce(payment_method,''))) = 'jazzcash'
    and payment_reference = p_payment_reference
    and payment_status = 'pending'
    and payment_receipt_path is null;

  if not found then
    raise exception 'Could not attach the receipt to this JazzCash order. Please contact the shop.';
  end if;
  return true;
end;
$$;

revoke all on function public.attach_order_payment_receipt(uuid,text,text) from public;
grant execute on function public.attach_order_payment_receipt(uuid,text,text) to anon, authenticated;

notify pgrst, 'reload schema';
