-- Hamd Collection: product discount pricing
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS original_price numeric(12,2), ADD COLUMN IF NOT EXISTS discount_percent numeric(5,2) NOT NULL DEFAULT 0;
ALTER TABLE public.products DROP CONSTRAINT IF EXISTS products_discount_percent_range;
ALTER TABLE public.products ADD CONSTRAINT products_discount_percent_range CHECK (discount_percent >= 0 AND discount_percent <= 100);
-- products.price stores the actual selling price after discount. Existing order placement uses products.price.
