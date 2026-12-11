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
