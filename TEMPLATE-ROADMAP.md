# Master Template Roadmap

## Goal
Create a repeatable, one-time website + admin installation based on the proven Hamd Curtains store. Every client gets an independent GitHub repository and Supabase project under accounts they own.

## Safety boundaries
- Production is `main`; template work is isolated on `master-template`.
- Do not run client migrations against the Hamd Curtains Supabase project.
- Never copy service-role keys, Resend API keys, passwords or other secrets into browser files or Git.
- Public anon/publishable keys are project-specific and must be replaced for every client.
- Remove Hamd Curtains' own Google verification token, canonical URLs, QR images, contact information, store assets and business metadata before any client deployment.
- Do not hand over until the fresh-client installation and checkout/order/admin flows have been tested.

## Work phases

### Phase 1 — Make the source reusable
- [ ] Add a central `shop-config.js` consumed by every customer-facing page and admin.
- [ ] Add a separate per-installation Supabase public config file (URL + anon/publishable key only).
- [ ] Replace hardcoded Hamd Curtains brand name, email, phone, address, social links, currency labels, canonical URLs and SEO metadata with configuration.
- [ ] Replace hardcoded administrator email checks with a secure per-project admin role/allowlist strategy.
- [ ] Update Edge Function CORS origins and admin checks for each deployment.
- [ ] Remove Hamd Curtains-only payment QR and product/hero images from the reusable starter.
- [ ] Review all SQL policies and functions for hardcoded Hamd Curtains email addresses.
- [ ] Consolidate the current SQL migrations into a numbered, verified fresh-install sequence.

### Phase 2 — Repeatable client installation
- [ ] Client creates/owns email, GitHub and Supabase accounts.
- [ ] Client creates a new Supabase project and invites the developer temporarily.
- [ ] Apply the verified SQL setup in the documented order.
- [ ] Configure the client's public Supabase URL and anon/publishable key.
- [ ] Deploy Edge Functions and set server-side secrets directly in the client's Supabase project.
- [ ] Create the client's admin Auth user and verify admin-only access.
- [ ] Create the client's GitHub repository from the clean template and enable hosting.
- [ ] Add the client's domain if purchased.
- [ ] Upload the client's logo, products, payment QR and business images.

### Phase 3 — Acceptance testing and handover
- [ ] Test mobile and desktop storefront.
- [ ] Test customer sign-up/sign-in and password recovery.
- [ ] Test product, variants, images, stock and category filters.
- [ ] Test cart, checkout, delivery fees and payment instructions.
- [ ] Test order creation, admin order updates, cancellation and stock restoration.
- [ ] Test tracking, reviews, customer management and Trash retention where enabled.
- [ ] Confirm no data or assets point to Hamd Curtains.
- [ ] Give the client account ownership, admin access, source code and setup guide.
- [ ] Remove temporary developer access after client confirms handover.

## Current limitations
This branch is a starting snapshot, not a finished generic template. The existing HTML pages still contain Hamd Curtains-specific values and Supabase connection settings. Do not use this branch to launch a client site until Phase 1 and a clean-install test are complete.


## Configuration progress (2026-12-16)
- Added `shop-config.js` on this working branch and loaded it before the Supabase client on the six data-connected pages.
- The storefront, product, account, orders, saved and admin pages now read their Supabase URL/key from `SHOP_CONFIG.integrations`.
- Admin owner-email checks now read `SHOP_CONFIG.admin.ownerEmail`.
- This is an initial configuration refactor only. Visible page copy, branding, currency labels, structured data, WhatsApp links and the info page still contain Hamd-specific values and need conversion.
- The current `shop-config.js` contains Hamd Curtains' existing public connection settings so this working copy can still connect to its original test data. **Do not give this branch to a client as-is. Replace the configuration with that client's own Supabase project before deployment.**
- No SQL, production data or production branch was changed in this step.
