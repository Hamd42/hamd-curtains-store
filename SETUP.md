# Hamd Curtains Sahiwal — Store setup

This starter includes a responsive storefront, product search and categories, shopping cart, checkout form, and database-backed order submission.

## A. Create the free database
1. Create a free project at https://supabase.com.
2. Open **SQL Editor → New query**.
3. Copy all of `supabase-schema.sql` into the editor and press **Run**.
4. Open **Project Settings → API** and copy the **Project URL** and **anon/public key**.
5. Never put the `service_role` key in the public website.

## B. Connect the website
Edit `index.html` and replace `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY` in the two constants near the bottom with your Project URL and anon/public key.

## C. Add products
In Supabase → **Table Editor → products → Insert row**, add each real product:
- name, category (Digital / Velvet / Net / Plain / Premium), color, description
- price (PKR number), image_url (public HTTPS product photo URL)
- active = true, stock = available quantity

Only enter real stock and actual prices. A public image URL can be stored in `image_url`.

## D. Publish on GitHub Pages
Keep your existing `hamd-curtains` QR profile repository unchanged.
Create a separate public repository named `hamd-curtains-store` under Hamd42. Upload `index.html` and `supabase-schema.sql` (and this guide).
Then Settings → Pages → Deploy from a branch → `main` → `/(root)` → Save.
Expected address: https://hamd42.github.io/hamd-curtains-store/

## E. Test
Add a test product, open the published store, place a test order, and confirm it appears in Supabase → Table Editor → orders. Delete the test order afterwards. Do not advertise checkout as live until this test succeeds.

## Payment status
Cash on Delivery can be used after database setup. JazzCash, Easypaisa and Bank Transfer are currently listed as manual choices only. Add your receiving details and payment instructions before accepting transfers. Automated payment gateway checkout is not included yet; it requires a merchant account, API credentials and secure server-side integration. Never paste secret gateway keys into the public HTML.

Orders can initially be viewed in Supabase's owner dashboard. A secure shop-owner admin dashboard can be built as the next stage.

## Shop details included
Phone: 03029521844
Address: Bery Wala Chowk, Sahiwal, Punjab, Pakistan
Directions: https://maps.app.goo.gl/QZJLaRjZ9uzWRJdv7
Email: hamdmarts.info@gmail.com
Facebook and TikTok links are included in the footer.
