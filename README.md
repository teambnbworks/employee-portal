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
7. Deploy the generated `dist/` to your hosting provider. Set the same Vite environment variables in its build settings.

## Admin bootstrap
Set `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, and `ADMIN_EMAIL` in a **local, private shell only**, then run `node scripts/set-admin.mjs`. The script updates trusted Auth app metadata and the profile role. Do not put the service-role key in `.env.local` for Vite, GitHub Actions, or client-side code. Do not commit real secrets.

## Employee workflow
Employee finds a genuinely interested client → sends company/client info PDF and confirms interest → collects complete discovery brief → registers client in portal → management reviews and contacts client → management confirms scope, price, timeline and project-specific commission → development team delivers → management marks lead Completed / Closed → employee submits appeal → management verifies and approves/rejects → if approved, management requests payout details → employee submits full name, CNIC and Easypaisa/JazzCash/bank account → management transfers externally and records actual amount/date → portal marks Paid and notifies employee.

## Commission policy
Default company policy communicated to employees: **20% commission on the agreed eligible project amount**, subject to written project-specific terms. Management should enter the final agreed commission amount in the lead record once the project is officially finalized. Payment is after successful completion/delivery and management verification, not automatically on initial deposit. Portal is a tracking/approval ledger; it does not initiate money transfers to wallets or banks.

## Security notes — review before production
- RLS is enabled on all tables. Employees see only their own leads, appeals and notifications; admin role is derived from trusted Auth `app_metadata`, not user-editable `user_metadata`.
- Payout submission uses a database RPC that validates the logged-in employee, appeal ownership and requested-details status. CNIC/account information is admin-readable only; it is not selectable by employees.
- Run RLS tests with separate admin and employee accounts before accepting real leads or CNIC details. Keep the database service-role secret server-side/local only.
- Employee IDs are unique but currently entered at sign-up; management must check assigned ID before activating. For stronger onboarding, implement invite codes / pre-created employee records before opening sign-up.
- Add a data-retention and privacy notice before collecting sensitive financial identifiers; limit admin access to trusted management.
- SQL file is a fresh-project initial schema. Do not run it again on an already initialized database without migration review.

## Important
This repository contains the implementation and SQL foundation. Supabase connection, owner/admin bootstrap, live hosting, production security testing and end-to-end account workflow must still be performed in the actual Supabase/hosting accounts; code commits alone do not deploy or activate the portal.
