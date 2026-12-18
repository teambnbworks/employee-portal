# BellnBrand Productions Employee Portal
React + TypeScript + Vite portal UI for employee login, client lead registration, project tracking, commission appeals and admin review.

## Setup
1. Create a dedicated Supabase project (do not reuse BellnBuy's database).
2. Run supabase/schema.sql in Supabase SQL Editor.
3. Configure email/password auth.
4. Set trusted app_metadata.role=admin on your owner account using a server-side Supabase Admin API only, and set that account's profiles.role to admin in the database. Never let users assign themselves admin.
5. Set employee profiles to status=active and assign unique Employee IDs before granting access.
6. Copy .env.example to .env.local and set Supabase URL + publishable/anon key. Never expose service_role keys in frontend.
7. npm install; npm run dev; npm run build.

## Captured lead fields
Client full name, company, email, phone, industry, location, lead source/channel, website type, purpose, pages, features, design preferences, reference links, budget, timeline, conversation summary, notes.

## Workflow
Employee registers lead → management reviews and contacts client → management updates status and eligible commission amount → management marks project Completed / Closed → employee submits commission appeal (only for closed projects, one per client/day) → admin verifies and approves/rejects → request payout details → record paid status and paid amount.

## Security / release note
This is a frontend starter and SQL baseline, not yet a production payout system. Before collecting real CNIC/bank data, implement a separate private payout-details table with admin-only read access, an employee-owned submission policy, and server-side/in-app notifications. UI's request-payout-details action is currently a placeholder. Test all RLS policies with employee and admin accounts before launch.