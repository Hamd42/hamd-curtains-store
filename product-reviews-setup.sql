-- Hamd Curtains customer reviews
-- Run once in Supabase > SQL Editor > New query.
create table if not exists public.product_reviews (
 id uuid primary key default gen_random_uuid(),
 product_id uuid not null references public.products(id) on delete cascade,
 customer_name text not null check(length(trim(customer_name)) between 2 and 80),
 rating integer not null check(rating between 1 and 5),
 review_text text not null check(length(trim(review_text)) between 8 and 1200),
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 created_at timestamptz not null default now()
);
create index if not exists product_reviews_product_status_idx on public.product_reviews(product_id,status,created_at desc);
-- Explicit table privileges are required in addition to RLS policies.
grant select, insert on table public.product_reviews to anon, authenticated;
grant update on table public.product_reviews to authenticated;

alter table public.product_reviews enable row level security;
drop policy if exists "Public can read approved product reviews" on public.product_reviews;
create policy "Public can read approved product reviews" on public.product_reviews for select to anon, authenticated using(status='approved');
drop policy if exists "Customers can submit pending product reviews" on public.product_reviews;
create policy "Customers can submit pending product reviews" on public.product_reviews for insert to anon, authenticated with check(status='pending' and length(trim(customer_name)) between 2 and 80 and rating between 1 and 5 and length(trim(review_text)) between 8 and 1200);
drop policy if exists "Shop admin can view all product reviews" on public.product_reviews;
create policy "Shop admin can view all product reviews" on public.product_reviews for select to authenticated using((auth.jwt()->>'email')='hamdmarts.info@gmail.com');
drop policy if exists "Shop admin can moderate product reviews" on public.product_reviews;
create policy "Shop admin can moderate product reviews" on public.product_reviews for update to authenticated using((auth.jwt()->>'email')='hamdmarts.info@gmail.com') with check((auth.jwt()->>'email')='hamdmarts.info@gmail.com');


-- Verified-purchase review migration for Hamd Curtains Sahiwal.
alter table public.product_reviews add column if not exists order_id uuid references public.orders(id) on delete set null;
alter table public.product_reviews add column if not exists verified_purchase boolean not null default false;
create unique index if not exists product_reviews_one_per_order_product on public.product_reviews(order_id,product_id) where order_id is not null;
update public.product_reviews set status='rejected', verified_purchase=false where order_id is null and status <> 'rejected';
drop policy if exists "Customers can submit pending product reviews" on public.product_reviews;
revoke insert on table public.product_reviews from anon, authenticated;
create or replace function public.submit_verified_product_review(p_order_id uuid,p_phone text,p_product_id uuid,p_rating integer,p_review_text text)
returns uuid language plpgsql security definer set search_path=public as $$
declare v_order public.orders%rowtype; v_review_id uuid;
begin
 if p_order_id is null or coalesce(trim(p_phone),'')='' or p_product_id is null then raise exception 'Please provide your order tracking number and checkout phone number.'; end if;
 if p_rating is null or p_rating<1 or p_rating>5 then raise exception 'Please choose a rating between 1 and 5.'; end if;
 if length(trim(coalesce(p_review_text,'')))<8 or length(trim(p_review_text))>1200 then raise exception 'Your review must be between 8 and 1200 characters.'; end if;
 select * into v_order from public.orders o where o.id=p_order_id and regexp_replace(coalesce(o.phone,''),'[^0-9]','','g')=regexp_replace(coalesce(p_phone,''),'[^0-9]','','g') for share;
 if not found then raise exception 'Could not find a matching order. Check your tracking number and checkout phone number.'; end if;
 if lower(coalesce(v_order.status,''))='cancelled' then raise exception 'This order was cancelled and cannot be used for a product review.'; end if;
 if not exists(select 1 from jsonb_array_elements(coalesce(v_order.items,'[]'::jsonb)) item where item->>'product_id'=p_product_id::text) then raise exception 'This order does not contain the product being reviewed.'; end if;
 insert into public.product_reviews(product_id,order_id,verified_purchase,customer_name,rating,review_text,status) values(p_product_id,v_order.id,true,coalesce(nullif(trim(v_order.customer_name),''),'Verified customer'),p_rating,trim(p_review_text),'pending') returning id into v_review_id;
 return v_review_id;
exception when unique_violation then raise exception 'A review for this product has already been submitted with this order.';
end; $$;
revoke all on function public.submit_verified_product_review(uuid,text,uuid,integer,text) from public;
grant execute on function public.submit_verified_product_review(uuid,text,uuid,integer,text) to anon,authenticated;
notify pgrst,'reload schema';
