# Shop Website Master Template (work in progress)

This branch is the isolated working copy for turning the Hamd Curtains store into a reusable website + admin template for one-time client projects.

## Production safety
- Live Hamd Curtains website remains on `main`: https://hamd42.github.io/hamd-curtains-store/
- All template development must happen on `master-template`.
- Never connect a client's website to the Hamd Curtains Supabase project.
- Each client owns their email, GitHub repository, Supabase project and domain (if any).

## Start here
1. Read `TEMPLATE-ROADMAP.md` for current implementation status.
2. Review `shop-config.example.js` (configuration contract; pages are not wired to it yet).
3. Collect details using `CLIENT-INTAKE.md`.
4. Follow `CLIENT-HANDOVER.md` at delivery.

## Important
This is a working copy, **not yet safe to deploy for a new client**. Existing pages still contain Hamd Curtains branding and direct Supabase connection values. The configuration file is currently a specification/example and is not yet consumed by the HTML pages. The database schema, SQL migrations, RLS policies and Edge Functions still need a complete clean-install/security audit.

Never commit Supabase service_role keys, Resend API keys, payment gateway secrets or passwords to the repository. Only the client's publishable/anon key may be used in public browser code.
