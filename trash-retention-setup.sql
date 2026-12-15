-- Hamd Curtains: 60-day Trash retention
-- Run once in Supabase SQL Editor.

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS trash_at timestamptz;

ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS deleted_was_active boolean;

-- pg_cron is available on Supabase projects that have the Cron extension enabled.
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Replace this job safely if the migration is run more than once.
DO $$
DECLARE job_id bigint;
BEGIN
  FOR job_id IN SELECT jobid FROM cron.job WHERE jobname = 'hamd-curtains-trash-cleanup'
  LOOP
    PERFORM cron.unschedule(job_id);
  END LOOP;
END $$;

-- Run daily. Only orders explicitly moved to Trash are deleted after 60 days.
-- Products are auto-deleted only when no remaining order JSON references them.
SELECT cron.schedule(
  'hamd-curtains-trash-cleanup',
  '17 3 * * *',
  $job$
    DELETE FROM public.orders
    WHERE trash_at IS NOT NULL
      AND trash_at < now() - interval '60 days';

    DELETE FROM public.products p
    WHERE p.deleted_at IS NOT NULL
      AND p.deleted_at < now() - interval '60 days'
      AND NOT EXISTS (
        SELECT 1
        FROM public.orders o
        CROSS JOIN LATERAL jsonb_array_elements(
          CASE WHEN jsonb_typeof(o.items) = 'array' THEN o.items ELSE '[]'::jsonb END
        ) AS item
        WHERE item->>'product_id' = p.id::text
      );
  $job$
);
