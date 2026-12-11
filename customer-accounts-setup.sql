-- Hamd Curtains customer accounts, wishlist and account-linked order history
-- Run once in Supabase Dashboard > SQL Editor. Existing orders and guest checkout are preserved.

alter table public.orders
  add column if not exists customer_id uuid references auth.users(id) on delete set null;

create index if not exists orders_customer_id_created_at_idx
  on public.orders(customer_id, created_at desc);

-- Attach authenticated checkouts to the signed-in customer.
create or replace function public.attach_customer_to_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null then
    new.customer_id := auth.uid();
  end if;
  return new;
end;
$$;

drop trigger if exists attach_customer_to_order_trigger on public.orders;
create trigger attach_customer_to_order_trigger
before insert on public.orders
for each row execute function public.attach_customer_to_order();

-- Customers can see only their own account-linked orders.
drop policy if exists "Customers can view their own orders" on public.orders;
create policy "Customers can view their own orders"
on public.orders for select to authenticated
using (customer_id = auth.uid());

grant select on public.orders to authenticated;

-- Saved products belong to the signed-in customer only.
create table if not exists public.customer_wishlist (
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create index if not exists customer_wishlist_user_created_idx
  on public.customer_wishlist(user_id, created_at desc);

alter table public.customer_wishlist enable row level security;

drop policy if exists "Customers can view their own wishlist" on public.customer_wishlist;
create policy "Customers can view their own wishlist"
on public.customer_wishlist for select to authenticated
using (user_id = auth.uid());

drop policy if exists "Customers can save to their own wishlist" on public.customer_wishlist;
create policy "Customers can save to their own wishlist"
on public.customer_wishlist for insert to authenticated
with check (user_id = auth.uid());

drop policy if exists "Customers can remove from their own wishlist" on public.customer_wishlist;
create policy "Customers can remove from their own wishlist"
on public.customer_wishlist for delete to authenticated
using (user_id = auth.uid());

grant select, insert, delete on public.customer_wishlist to authenticated;
notify pgrst, 'reload schema';
