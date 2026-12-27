-- Hamd Collection: customer review photo uploads
-- Run once in Supabase > SQL Editor > New query.
-- Photos are publicly viewable only because they are displayed with approved public reviews.
-- Uploads are limited to image formats and 5 MB per file.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-review-photos', 'product-review-photos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Add the review photo column before policies reference it.
alter table public.product_reviews
  add column if not exists photo_path text;

drop policy if exists "Public can view product review photos" on storage.objects;
create policy "Public can view product review photos"
on storage.objects for select
to anon, authenticated
using (
  bucket_id = 'product-review-photos'
  and (
    exists (
      select 1 from public.product_reviews r
      where r.photo_path = storage.objects.name and r.status = 'approved'
    )
    or (auth.jwt()->>'email') = 'hamdmarts.info@gmail.com'
  )
);

drop policy if exists "Customers can upload product review photos" on storage.objects;
create policy "Customers can upload product review photos"
on storage.objects for insert
to anon, authenticated
with check (
  bucket_id = 'product-review-photos'
  and name ~ '^[0-9a-fA-F-]{36}/[0-9]+-[a-z0-9]+\.(jpg|png|webp)$'
);

-- Replace the existing verified-review function with a photo-aware version.
drop function if exists public.submit_verified_product_review(uuid,text,uuid,integer,text);
drop function if exists public.submit_verified_product_review(uuid,text,uuid,integer,text,text);

create or replace function public.submit_verified_product_review(
  p_order_id uuid,
  p_phone text,
  p_product_id uuid,
  p_rating integer,
  p_review_text text,
  p_photo_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_review_id uuid;
begin
  if p_order_id is null or coalesce(trim(p_phone),'')='' or p_product_id is null then
    raise exception 'Please provide your order tracking number and checkout phone number.';
  end if;
  if p_rating is null or p_rating<1 or p_rating>5 then
    raise exception 'Please choose a rating between 1 and 5.';
  end if;
  if length(trim(coalesce(p_review_text,'')))<8 or length(trim(p_review_text))>1200 then
    raise exception 'Your review must be between 8 and 1200 characters.';
  end if;
  if p_photo_path is not null and (
    length(p_photo_path)>300
    or split_part(p_photo_path,'/',1)<>p_product_id::text
    or p_photo_path !~ '^[0-9a-fA-F-]{36}/[0-9]+-[a-z0-9]+\.(jpg|png|webp)$'
  ) then
    raise exception 'The uploaded review photo is not valid.';
  end if;

  select * into v_order
  from public.orders o
  where o.id=p_order_id
    and regexp_replace(coalesce(o.phone,''),'[^0-9]','','g')=regexp_replace(coalesce(p_phone,''),'[^0-9]','','g')
  for share;

  if not found then
    raise exception 'Could not find a matching order. Check your tracking number and checkout phone number.';
  end if;
  if lower(coalesce(v_order.status,''))='cancelled' then
    raise exception 'This order was cancelled and cannot be used for a product review.';
  end if;
  if not exists (
    select 1 from jsonb_array_elements(coalesce(v_order.items,'[]'::jsonb)) item
    where item->>'product_id'=p_product_id::text
  ) then
    raise exception 'This order does not contain the product being reviewed.';
  end if;

  insert into public.product_reviews(
    product_id,order_id,verified_purchase,customer_name,rating,review_text,status,photo_path
  )
  values(
    p_product_id,v_order.id,true,coalesce(nullif(trim(v_order.customer_name),''),'Verified customer'),
    p_rating,trim(p_review_text),'pending',p_photo_path
  )
  returning id into v_review_id;

  return v_review_id;
exception when unique_violation then
  raise exception 'A review for this product has already been submitted with this order.';
end;
$$;

revoke all on function public.submit_verified_product_review(uuid,text,uuid,integer,text,text) from public;
grant execute on function public.submit_verified_product_review(uuid,text,uuid,integer,text,text) to anon,authenticated;
notify pgrst,'reload schema';
