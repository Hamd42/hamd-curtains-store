-- Run in Supabase > SQL Editor > New query
create extension if not exists pgcrypto;
create table if not exists public.products (
 id uuid primary key default gen_random_uuid(), name text not null,
 category text not null default 'Premium', color text, description text,
 price numeric(12,2) not null check(price>=0), image_url text,
 is_active boolean not null default true, stock integer not null default 0,
 created_at timestamptz not null default now()
);
create table if not exists public.orders (
 id uuid primary key default gen_random_uuid(), customer_name text not null,
 phone text not null, address text not null, city text not null,
 payment_method text not null check(payment_method in ('Cash on Delivery','JazzCash','Easypaisa','Bank Transfer')),
 notes text, items jsonb not null, total numeric(12,2) not null check(total>=0),
 status text not null default 'new', created_at timestamptz not null default now()
);
alter table public.products enable row level security;
alter table public.orders enable row level security;
drop policy if exists "Anyone can view active products" on public.products;
create policy "Anyone can view active products" on public.products for select using(is_active=true);
drop policy if exists "Customers can submit orders" on public.orders;
create policy "Customers can submit orders" on public.orders for insert with check(customer_name<>'' and phone<>'' and address<>'' and city<>'' and jsonb_typeof(items)='array');
-- Orders are not publicly readable. View them only in the Supabase owner dashboard.

-- Private order access for the shop administrator only.
-- The matching Supabase Auth user must use hamdmarts.info@gmail.com.
drop policy if exists "Shop admin can view orders" on public.orders;
create policy "Shop admin can view orders"
on public.orders for select to authenticated
using ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can update orders" on public.orders;
create policy "Shop admin can update orders"
on public.orders for update to authenticated
using ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com')
with check ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');
