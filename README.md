# Shop Website Master Template (work in progress)

This branch is the isolated working copy for turning the Hamd Curtains store into a reusable website + admin template for one-time client projects.

## Important safety rule
- The production website remains on `main`: https://hamd42.github.io/hamd-curtains-store/
- Do all template development on `master-template`.
- Never connect a client's website to the Hamd Curtains Supabase project.
- Every client must own their email, GitHub repository, Supabase project and domain (if any).

## Current status
This branch currently starts from the working Hamd Curtains store. It is **not yet safe to deploy for a new client**. The next work is to remove Hamd Curtains-specific branding, account emails, phone/address, domain/SEO verification, payment QR/assets, Supabase URL/key references and Edge Function origin/admin allowlists, then wire all pages to a central shop configuration.

See:
- `TEMPLATE-ROADMAP.md`
- `shop-config.example.js`
- `CLIENT-HANDOVER.md`

## Target delivery model
Build once, configure per shop, install into the client's own accounts, test, hand over and remove developer access. No ongoing client management is included.
