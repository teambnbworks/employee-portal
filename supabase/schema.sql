-- BellnBrand Employee Portal: run once in a dedicated Supabase project.
create extension if not exists pgcrypto;
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade,full_name text not null,employee_id text not null unique,role text not null default 'employee' check(role in('employee','admin')),status text not null default 'pending' check(status in('pending','active','suspended')),phone text,joined_at timestamptz not null default now());
create table public.leads(id uuid primary key default gen_random_uuid(),employee_id uuid not null references public.profiles(id),client_name text not null,business_name text not null,email text,phone text not null,industry text,location text,existing_website text,social_links text,source text not null,channel text not null,website_type text not null,purpose text not null,pages text,features text,design text,reference_links text,budget text,timeline text,conversation_summary text not null,client_interest_confirmed boolean not null default false,notes text,status text not null default 'New lead' check(status in('New lead','In review','Contacted by management','In progress','Completed / Closed','Not proceeding')),eligible_project_amount numeric(12,2) not null default 0 check(eligible_project_amount>=0),commission_amount numeric(12,2) not null default 0 check(commission_amount>=0),management_note text,project_started_at timestamptz,closed_at timestamptz,created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.commission_appeals(id uuid primary key default gen_random_uuid(),lead_id uuid not null unique references public.leads(id),employee_id uuid not null references public.profiles(id),amount numeric(12,2) not null check(amount>=0),status text not null default 'Pending verification' check(status in('Pending verification','Rejected','Approved','Payment details requested','Details submitted','Paid')),admin_note text,paid_amount numeric(12,2),paid_at timestamptz,created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.payout_details(id uuid primary key default gen_random_uuid(),appeal_id uuid not null unique references public.commission_appeals(id),employee_id uuid not null references public.profiles(id),method text not null check(method in('Easypaisa','JazzCash','Bank transfer')),full_name text not null,account_number text not null,cnic text not null,bank_name text,submitted_at timestamptz not null default now());
create table public.portal_notifications(id uuid primary key default gen_random_uuid(),employee_id uuid not null references public.profiles(id),appeal_id uuid references public.commission_appeals(id),lead_id uuid references public.leads(id),title text not null,body text not null,read_at timestamptz,created_at timestamptz not null default now());
create index leads_employee_created on public.leads(employee_id,created_at desc);create index leads_status on public.leads(status);create index appeals_employee_created on public.commission_appeals(employee_id,created_at desc);create index notifications_employee_unread on public.portal_notifications(employee_id,read_at,created_at desc);
create or replace function public.is_portal_admin()
returns boolean language sql stable security definer
set search_path=public set row_security=off
as $ select exists(select 1 from public.profiles where id=auth.uid() and role='admin' and status='active'); $;
create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path=public as $$ begin new.updated_at=now();return new;end;$$;
create trigger leads_touch before update on public.leads for each row execute function public.touch_updated_at();create trigger appeals_touch before update on public.commission_appeals for each row execute function public.touch_updated_at();
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$ begin insert into public.profiles(id,full_name,employee_id,role,status,phone) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','Employee'),coalesce(new.raw_user_meta_data->>'employee_id','BB-'||upper(substr(replace(new.id::text,'-',''),1,8))),'employee','pending',new.raw_user_meta_data->>'phone');return new;end;$$;
drop trigger if exists on_auth_user_created on auth.users;create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.notify_lead_status() returns trigger language plpgsql security definer set search_path=public as $$ begin if new.status is distinct from old.status then insert into public.portal_notifications(employee_id,lead_id,title,body) values(new.employee_id,new.id,'Client project status updated',new.business_name||' status is now: '||new.status||coalesce(case when new.management_note<>'' then '. Management note: '||new.management_note end,''));end if;return new;end;$$;
create trigger lead_status_notification after update of status on public.leads for each row execute function public.notify_lead_status();
create or replace function public.notify_appeal_status() returns trigger language plpgsql security definer set search_path=public as $$ declare t text;b text;begin if new.status is distinct from old.status then t:=case new.status when 'Rejected' then 'Commission appeal update' when 'Approved' then 'Commission appeal approved' when 'Payment details requested' then 'Payout details required' when 'Details submitted' then 'Payout details received' when 'Paid' then 'Commission payment recorded' else 'Commission appeal update' end;b:=case new.status when 'Rejected' then 'Your appeal was not approved. Management note: '||coalesce(new.admin_note,'Please contact management.') when 'Approved' then 'Your appeal passed verification.' when 'Payment details requested' then 'Please submit Easypaisa, JazzCash or bank payout details in the portal.' when 'Details submitted' then 'Your payout details were submitted. Management will process the transfer.' when 'Paid' then 'Payment of PKR '||coalesce(new.paid_amount,new.amount)::text||' has been recorded. Payment date: '||coalesce(new.paid_at::date::text,'not set') else coalesce(new.admin_note,'Your appeal status has changed.') end;insert into public.portal_notifications(employee_id,appeal_id,title,body) values(new.employee_id,new.id,t,b);end if;return new;end;$$;
create trigger appeal_status_notification after update of status on public.commission_appeals for each row execute function public.notify_appeal_status();
create or replace function public.submit_payout_details(p_appeal_id uuid,p_method text,p_full_name text,p_account_number text,p_cnic text,p_bank_name text default null) returns uuid language plpgsql security definer set search_path=public as $$ declare a public.commission_appeals%rowtype;d uuid;begin select * into a from public.commission_appeals where id=p_appeal_id for update;if not found or a.employee_id<>auth.uid() then raise exception 'Appeal not found or not yours';end if;if a.status<>'Payment details requested' then raise exception 'Management must request payout details first';end if;if p_method not in('Easypaisa','JazzCash','Bank transfer') then raise exception 'Invalid payout method';end if;if length(trim(p_full_name))<3 or length(trim(p_account_number))<8 or length(trim(p_cnic))<13 then raise exception 'Please enter valid payout information';end if;insert into public.payout_details(appeal_id,employee_id,method,full_name,account_number,cnic,bank_name) values(a.id,a.employee_id,p_method,trim(p_full_name),trim(p_account_number),trim(p_cnic),nullif(trim(p_bank_name),'')) returning id into d;update public.commission_appeals set status='Details submitted' where id=a.id;return d;end;$$;
revoke all on function public.submit_payout_details(uuid,text,text,text,text,text) from public;grant execute on function public.submit_payout_details(uuid,text,text,text,text,text) to authenticated;
alter table public.profiles enable row level security;alter table public.leads enable row level security;alter table public.commission_appeals enable row level security;alter table public.payout_details enable row level security;alter table public.portal_notifications enable row level security;
create policy "profiles self or admin read" on public.profiles for select to authenticated using(id=auth.uid() or public.is_portal_admin());create policy "admin manages employee profiles" on public.profiles for update to authenticated using(public.is_portal_admin()) with check(public.is_portal_admin());
create policy "employees and admin read leads" on public.leads for select to authenticated using(employee_id=auth.uid() or public.is_portal_admin());create policy "active employee submits leads" on public.leads for insert to authenticated with check(employee_id=auth.uid() and client_interest_confirmed and exists(select 1 from public.profiles p where p.id=auth.uid() and p.status='active' and p.role='employee'));create policy "admin updates leads only" on public.leads for update to authenticated using(public.is_portal_admin()) with check(public.is_portal_admin());
create policy "employee and admin read appeals" on public.commission_appeals for select to authenticated using(employee_id=auth.uid() or public.is_portal_admin());create policy "employee appeals completed own lead once" on public.commission_appeals for insert to authenticated with check(employee_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.status='active') and exists(select 1 from public.leads l where l.id=lead_id and l.employee_id=auth.uid() and l.status='Completed / Closed' and l.commission_amount=amount) and not exists(select 1 from public.commission_appeals a where a.employee_id=auth.uid() and a.created_at>=date_trunc('day',now())));create policy "admin reviews appeals" on public.commission_appeals for update to authenticated using(public.is_portal_admin()) with check(public.is_portal_admin());
create policy "no direct payout details insert" on public.payout_details for insert to authenticated with check(false);create policy "admin reads payout details" on public.payout_details for select to authenticated using(public.is_portal_admin());create policy "admin updates payout details" on public.payout_details for update to authenticated using(public.is_portal_admin()) with check(public.is_portal_admin());
create policy "employee reads own notifications" on public.portal_notifications for select to authenticated using(employee_id=auth.uid() or public.is_portal_admin());create policy "employee marks own notifications read" on public.portal_notifications for update to authenticated using(employee_id=auth.uid()) with check(employee_id=auth.uid());
-- Notifications are created only by trusted database triggers. Bootstrap owner: set profiles.role=admin AND trusted auth app_metadata.role=admin server-side. Never expose service_role key in frontend.

-- Explicit API grants paired with the RLS policies above.
grant select on public.profiles to authenticated;
grant update on public.profiles to authenticated;
grant select,insert,update on public.leads to authenticated;
grant select,insert,update on public.commission_appeals to authenticated;
grant select,insert,update on public.payout_details to authenticated;
grant select on public.portal_notifications to authenticated;
revoke update on public.portal_notifications from authenticated;
grant update(read_at) on public.portal_notifications to authenticated;

drop policy if exists "employee appeals completed own lead once" on public.commission_appeals;
create policy "employee appeals completed own lead once" on public.commission_appeals for insert to authenticated with check(employee_id=auth.uid() and amount>0 and exists(select 1 from public.profiles p where p.id=auth.uid() and p.status='active') and exists(select 1 from public.leads l where l.id=lead_id and l.employee_id=auth.uid() and l.status='Completed / Closed' and l.commission_amount>0 and l.commission_amount=amount) and not exists(select 1 from public.commission_appeals a where a.employee_id=auth.uid() and a.created_at>=date_trunc('day',now())));


-- Employee portal authentication policy:
-- Email ownership confirmation is bypassed for this private employee portal.
-- Account activation remains a separate management-controlled profile.status check.
create or replace function public.portal_autoconfirm_email()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email is not null then
    new.email_confirmed_at := coalesce(new.email_confirmed_at, now());
  end if;
  return new;
end;
$$;
drop trigger if exists portal_autoconfirm_email_before_insert on auth.users;
create trigger portal_autoconfirm_email_before_insert
before insert on auth.users
for each row execute function public.portal_autoconfirm_email();

-- Public employee signup must never grant administrator privileges.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles(id,full_name,employee_id,role,status,phone)
  values(
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''),'Employee'),
    coalesce(nullif(trim(new.raw_user_meta_data->>'employee_id'),''),'BB-'||upper(substr(replace(new.id::text,'-',''),1,8))),
    'employee',
    'pending',
    new.raw_user_meta_data->>'phone'
  );
  return new;
end;
$$;

-- Admin-only permanent employee deletion, including all linked business and payout records.
create or replace function public.admin_delete_employee(p_employee_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and status = 'active'
  ) then
    raise exception 'Only active portal admins can delete employees';
  end if;
  if p_employee_id = auth.uid() then
    raise exception 'Admins cannot delete their own account from this screen';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = p_employee_id and role = 'employee'
  ) then
    raise exception 'Employee not found';
  end if;
  delete from public.portal_notifications where employee_id = p_employee_id;
  delete from public.payout_details where employee_id = p_employee_id;
  delete from public.commission_appeals where employee_id = p_employee_id;
  delete from public.leads where employee_id = p_employee_id;
  delete from auth.users where id = p_employee_id;
end;
$$;
revoke all on function public.portal_autoconfirm_email() from public, anon, authenticated;
revoke all on function public.admin_delete_employee(uuid) from public, anon, authenticated;
grant execute on function public.admin_delete_employee(uuid) to authenticated;
