-- Hamd Collection: add product highlights / search phrases
-- Run once in Supabase > SQL Editor > New query.
alter table public.products
add column if not exists seo_keywords text not null default '';
