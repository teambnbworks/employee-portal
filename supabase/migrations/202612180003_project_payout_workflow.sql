alter table public.profiles
  add column if not exists payout_method text,
  add column if not exists payout_full_name text,
  add column if not exists payout_account_number text,
  add column if not exists payout_cnic text,
  add column if not exists payout_bank_name text,
  add column if not exists payout_submitted_at timestamptz;

alter table public.leads
  add column if not exists payout_status text not null default 'Not requested',
  add column if not exists paid_commission_amount numeric not null default 0,
  add column if not exists business_share_amount numeric not null default 0,
  add column if not exists commission_paid_at timestamptz;

revoke update on public.profiles from authenticated;
grant update(payout_method,payout_full_name,payout_account_number,payout_cnic,payout_bank_name,payout_submitted_at,role,status) on public.profiles to authenticated;
drop policy if exists "employee updates own payout profile" on public.profiles;
create policy "employee updates own payout profile" on public.profiles
for update to authenticated
using (id=auth.uid() and role='employee' and status='active')
with check (id=auth.uid() and role='employee' and status='active');

create or replace function public.admin_prepare_project_payout(p_lead_id uuid,p_project_amount numeric)
returns void language plpgsql security definer set search_path=''
as $$
declare v_employee uuid; v_name text; v_commission numeric;
begin
 if auth.uid() is null or not exists(select 1 from public.profiles where id=auth.uid() and role='admin' and status='active') then raise exception 'Only active administrators can request project payout'; end if;
 if p_project_amount is null or p_project_amount<=0 then raise exception 'Enter a project amount greater than zero'; end if;
 select employee_id,business_name into v_employee,v_name from public.leads where id=p_lead_id for update;
 if v_employee is null then raise exception 'Project not found'; end if;
 v_commission=round(p_project_amount*0.20,2);
 update public.leads set eligible_project_amount=p_project_amount,commission_amount=v_commission,business_share_amount=p_project_amount-v_commission,payout_status='Awaiting employee details',status='Awaiting payout details',closed_at=null,updated_at=now() where id=p_lead_id;
 insert into public.portal_notifications(employee_id,lead_id,title,body) values(v_employee,p_lead_id,'Project ready for payout details','Your project "'||coalesce(v_name,'project')||'" is ready for closure. Please save your payout account details in your profile so management can transfer your commission of PKR '||v_commission||'.');
end; $$;

create or replace function public.employee_submit_project_payout(p_lead_id uuid)
returns void language plpgsql security definer set search_path=''
as $$
declare v_employee uuid; v_status text; v_method text; v_name text; v_account text;
begin
 if auth.uid() is null then raise exception 'Please sign in'; end if;
 select employee_id,payout_status into v_employee,v_status from public.leads where id=p_lead_id;
 if v_employee is null or v_employee<>auth.uid() then raise exception 'Project not found for this employee'; end if;
 if v_status<>'Awaiting employee details' then raise exception 'This project is not requesting payout details'; end if;
 select payout_method,payout_full_name,payout_account_number into v_method,v_name,v_account from public.profiles where id=auth.uid() and role='employee' and status='active';
 if v_method is null or length(trim(v_name))<3 or length(trim(v_account))<8 then raise exception 'Save your payout account details in your profile first'; end if;
 update public.leads set payout_status='Awaiting transfer',status='Awaiting transfer',updated_at=now() where id=p_lead_id;
end; $$;

create or replace function public.admin_mark_project_paid(p_lead_id uuid,p_paid_amount numeric default null)
returns void language plpgsql security definer set search_path=''
as $$
declare v_employee uuid; v_commission numeric; v_name text; v_method text; v_full_name text; v_account text;
begin
 if auth.uid() is null or not exists(select 1 from public.profiles where id=auth.uid() and role='admin' and status='active') then raise exception 'Only active administrators can close paid projects'; end if;
 select l.employee_id,l.commission_amount,l.business_name,p.payout_method,p.payout_full_name,p.payout_account_number into v_employee,v_commission,v_name,v_method,v_full_name,v_account from public.leads l join public.profiles p on p.id=l.employee_id where l.id=p_lead_id and l.payout_status='Awaiting transfer' for update of l;
 if v_employee is null then raise exception 'Project is not awaiting transfer'; end if;
 if v_method is null or v_full_name is null or v_account is null then raise exception 'Employee has not submitted payout details yet'; end if;
 if p_paid_amount is not null and p_paid_amount<>v_commission then raise exception 'Transferred amount must match the calculated commission'; end if;
 update public.leads set status='Completed / Closed',payout_status='Paid and closed',paid_commission_amount=v_commission,business_share_amount=eligible_project_amount-v_commission,commission_paid_at=now(),closed_at=now(),updated_at=now() where id=p_lead_id;
 insert into public.portal_notifications(employee_id,lead_id,title,body) values(v_employee,p_lead_id,'Commission transferred and project closed','Management marked your commission of PKR '||v_commission||' as paid for "'||coalesce(v_name,'project')||'". The project is now finally closed.');
end; $$;

revoke all on function public.admin_prepare_project_payout(uuid,numeric) from public,anon;
revoke all on function public.employee_submit_project_payout(uuid) from public,anon;
revoke all on function public.admin_mark_project_paid(uuid,numeric) from public,anon;
grant execute on function public.admin_prepare_project_payout(uuid,numeric) to authenticated;
grant execute on function public.employee_submit_project_payout(uuid) to authenticated;
grant execute on function public.admin_mark_project_paid(uuid,numeric) to authenticated;
