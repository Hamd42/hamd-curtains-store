-- Hamd Curtains Sahiwal: enable product management from admin.html
-- Run this once in Supabase > SQL Editor > New query.

-- Let the shop administrator view every product, including hidden products.
drop policy if exists "Shop admin can view all products" on public.products;
create policy "Shop admin can view all products"
on public.products for select to authenticated
using ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

-- Only the shop administrator can add, edit, or delete products.
drop policy if exists "Shop admin can insert products" on public.products;
create policy "Shop admin can insert products"
on public.products for insert to authenticated
with check ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can update products" on public.products;
create policy "Shop admin can update products"
on public.products for update to authenticated
using ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com')
with check ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can delete products" on public.products;
create policy "Shop admin can delete products"
on public.products for delete to authenticated
using ((auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

-- Create a public image bucket. Visitors can view images; only the shop admin can upload, replace, or delete them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images', 'product-images', true, 8388608, array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do update
set public = true,
    file_size_limit = 8388608,
    allowed_mime_types = array['image/jpeg','image/png','image/webp','image/gif'];

drop policy if exists "Public can view Hamd product images" on storage.objects;
create policy "Public can view Hamd product images"
on storage.objects for select to public
using (bucket_id = 'product-images');

drop policy if exists "Shop admin can upload Hamd product images" on storage.objects;
create policy "Shop admin can upload Hamd product images"
on storage.objects for insert to authenticated
with check (bucket_id = 'product-images' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can update Hamd product images" on storage.objects;
create policy "Shop admin can update Hamd product images"
on storage.objects for update to authenticated
using (bucket_id = 'product-images' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com')
with check (bucket_id = 'product-images' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');

drop policy if exists "Shop admin can delete Hamd product images" on storage.objects;
create policy "Shop admin can delete Hamd product images"
on storage.objects for delete to authenticated
using (bucket_id = 'product-images' and (auth.jwt() ->> 'email') = 'hamdmarts.info@gmail.com');
