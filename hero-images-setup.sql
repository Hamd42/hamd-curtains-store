-- Hamd Curtains: dedicated homepage hero slideshow images
-- Run this once in Supabase Dashboard > SQL Editor.
create table if not exists public.hero_slides (
  id uuid primary key default gen_random_uuid(),
  image_url text not null,
  storage_path text not null,
  sort_order integer not null default 1,
  created_at timestamptz not null default now()
);
alter table public.hero_slides enable row level security;
drop policy if exists "Public can view hero slides" on public.hero_slides;
create policy "Public can view hero slides" on public.hero_slides
for select to anon, authenticated using (true);
drop policy if exists "Shop admin can manage hero slides" on public.hero_slides;
create policy "Shop admin can manage hero slides" on public.hero_slides
for all to authenticated
using ((auth.jwt()->>'email') = 'hamdmarts.info@gmail.com')
with check ((auth.jwt()->>'email') = 'hamdmarts.info@gmail.com');

-- Store hero photos in a dedicated folder inside the existing public product-images bucket.
-- These policies restrict writes to the shop administrator and the hero-slides folder.
drop policy if exists "Shop admin upload hero images" on storage.objects;
create policy "Shop admin upload hero images" on storage.objects
for insert to authenticated
with check (bucket_id = 'product-images' and (storage.foldername(name))[1] = 'hero-slides' and (auth.jwt()->>'email') = 'hamdmarts.info@gmail.com');
drop policy if exists "Shop admin delete hero images" on storage.objects;
create policy "Shop admin delete hero images" on storage.objects
for delete to authenticated
using (bucket_id = 'product-images' and (storage.foldername(name))[1] = 'hero-slides' and (auth.jwt()->>'email') = 'hamdmarts.info@gmail.com');

-- Explicit table privileges are required in addition to the RLS policies above.
grant usage on schema public to anon, authenticated;
grant select on table public.hero_slides to anon;
grant select, insert, update, delete on table public.hero_slides to authenticated;
