# Client Account Setup & Handover

## Before development
Ask the client to create or provide access to accounts they own:
1. Business email address with recovery phone/email controlled by the client.
2. GitHub account.
3. Supabase account.
4. Domain registrar account, only if the client is buying a custom domain.

The client remains the owner and billing contact for these services. Do not ask the client to send passwords. Use temporary collaborator invitations instead.

## During development
- Create the website repository under the client's GitHub account.
- Create the Supabase project under the client's Supabase account.
- Keep the database, storage, authentication users and Edge Functions inside that project.
- Store server secrets only in Supabase project secrets / deployment environment, never in HTML, JavaScript committed to Git, screenshots or chat.
- Record which SQL setup scripts were applied and their order.
- Use temporary developer access only for the build.

## Before handover
- Test the full customer journey and admin functions.
- Confirm the client's admin login works and password recovery email reaches the client.
- Confirm the project has no dependency on Hamd Curtains' Supabase project, assets, email, phone, URLs or credentials.
- Confirm the client controls GitHub, Supabase, domain, email and any payment account.
- Provide a short inventory of website URL, admin URL, repository URL, Supabase project reference, configured features and any recurring third-party costs.
- Explain that the client is responsible for ongoing hosting, database usage, backups, account security, content, products, orders and future changes after handover.
- Remove temporary developer collaborator access after the client confirms everything works.

## Handover acceptance
Client confirms:
- [ ] I can sign in to my GitHub account and access my website source code.
- [ ] I can sign in to my Supabase account and access my project.
- [ ] I can sign in to my website admin panel.
- [ ] I control my business email and recovery methods.
- [ ] I have received the website and admin links and setup notes.
- [ ] I understand that future maintenance and changes are not included unless separately agreed.
