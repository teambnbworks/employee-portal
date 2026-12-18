-- Employee portal auth and employee deletion hardening.
-- Email confirmation is bypassed as requested; management activation remains enforced by profiles.status.
create or replace function public.portal_autoconfirm_email()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.email is not null then
    new.email_confirmed_at := coalesce(new.email_confirmed_at, now());
  end if;
  return new;
end;
$$;
drop trigger if exists portal_autoconfirm_email_before_insert on auth.users;
create trigger portal_autoconfirm_email_before_insert
before insert on auth.users for each row
execute function public.portal_autoconfirm_email();

-- Never grant admin role through public signup, even for the owner's email.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id,full_name,employee_id,role,status,phone)
  values(
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''),'Employee'),
    coalesce(nullif(trim(new.raw_user_meta_data->>'employee_id'),''),'BB-'||upper(substr(replace(new.id::text,'-',''),1,8))),
    'employee','pending',new.raw_user_meta_data->>'phone'
  );
  return new;
end;
$$;

create or replace function public.admin_delete_employee(p_employee_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.profiles where id=auth.uid() and role='admin' and status='active'
  ) then raise exception 'Only active portal admins can delete employees'; end if;
  if p_employee_id=auth.uid() then raise exception 'Admins cannot delete their own account from this screen'; end if;
  if not exists (select 1 from public.profiles where id=p_employee_id and role='employee') then
    raise exception 'Employee not found';
  end if;
  delete from public.portal_notifications where employee_id=p_employee_id;
  delete from public.payout_details where employee_id=p_employee_id;
  delete from public.commission_appeals where employee_id=p_employee_id;
  delete from public.leads where employee_id=p_employee_id;
  delete from auth.users where id=p_employee_id;
end;
$$;
revoke all on function public.portal_autoconfirm_email() from public, anon, authenticated;
revoke all on function public.admin_delete_employee(uuid) from public, anon, authenticated;
grant execute on function public.admin_delete_employee(uuid) to authenticated;
