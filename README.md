# BellnBrand Productions — Employee & Commission Portal

A responsive React + TypeScript + Vite employee workspace backed by Supabase Auth and PostgreSQL/RLS. Designed for BellnBrand's client discovery → management handover → project completion → commission appeal → verified payout workflow.

## Included
- Email/password sign-up and sign-in; pending/active/suspended employee access states.
- Employee ID, personal profile and own-client visibility.
- Full client handover form: name, business, email, phone, industry, city, website/social links, source, contact channel, site type/purpose, pages, functionality, design preferences, references, budget, timeline, conversation context, genuine-interest confirmation and notes.
- Management lead list with employee name + employee ID, submission date, full brief, status controls, project amount, agreed commission, and management notes.
- Status change notifications inside the employee portal.
- Commission appeal only for own completed/closed lead, same commission amount as management records, one appeal per employee per calendar day, one appeal per lead.
- Admin approve/reject, notes, request payout details, secure Easypaisa/JazzCash/bank payout form, payout details review, actual paid amount/date, Paid status and automatic in-app notifications.
- Employee commission center, appeal status and notifications.
- Admin employee directory, activation/suspension, all leads, monthly lead count, closed project count, commission earned, commission paid, average days between lead submissions, appeal queue and payment ledger.
- Responsive professional dark-green BellnBrand styling.

## Local setup
1. Create a **dedicated Supabase project** for this portal; do not reuse BellnBuy's project/database.
2. In Supabase SQL Editor, run `supabase/schema.sql` once.
3. Enable Email + Password under Supabase Authentication. For real employee onboarding, disable public self-sign-up after creating employee accounts/invites, or implement invitation-only sign-up. The current UI signup creates a pending profile; only admin can activate it.
4. Create the owner/admin Auth account first. Use the local-only admin bootstrap script described below to set its trusted `app_metadata.role=admin` and database profile role. Never grant admin role from user-editable metadata.
5. Copy `.env.example` to `.env.local`; enter Supabase URL and publishable/anon key.
6. Run `npm install`, `npm run dev`; production build: `npm run build`.
7. Deploy the generated `dist` directory to your hosting document root.

## Hosting deployment
The GitHub Actions workflow `.github/workflows/deploy-infinityfree.yml` builds the app and uploads `dist/` to the configured InfinityFree FTP directory. Configure repository Actions secrets: `FTP_SERVER`, `FTP_USERNAME`, `FTP_PASSWORD`, and `FTP_SERVER_DIR`.

## Production portal
- Website: https://teambnbportal.site.je/
- Admin sign-in: https://teambnbportal.site.je/admin
- Supabase project: https://supabase.com/dashboard/project/painwsdsqalsuashdrpw

