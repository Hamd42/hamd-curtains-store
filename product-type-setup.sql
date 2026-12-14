-- Hamd Curtains: separate product type from design/fabric category.
-- Run this once in Supabase SQL Editor before using the updated admin form.

ALTER TABLE public.products
ADD COLUMN IF NOT EXISTS product_type text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'products_product_type_allowed'
      AND conrelid = 'public.products'::regclass
  ) THEN
    ALTER TABLE public.products
    ADD CONSTRAINT products_product_type_allowed
    CHECK (
      product_type IS NULL OR product_type IN (
        'Curtains',
        'Sofa Covers',
        'Mattress Covers',
        'Bedsheets',
        'Foot Mats',
        'Door Mats',
        'Other Home Furnishings'
      )
    );
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS products_product_type_active_idx
ON public.products (product_type)
WHERE is_active = true;
