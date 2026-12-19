-- Pre-launch compliance: invite-code hygiene, in-app account deletion, and family-content reports.
-- Apply after 20261125000000_brunello_schema.sql. Safe to re-run: objects use IF NOT EXISTS / CREATE OR REPLACE.

-- Invite codes stay readable to the two parents (the creator must be able to share them),
-- but unused codes now expire and join attempts are rate-limited.
alter table public.pets
  add column if not exists invite_expires_at timestamptz not null default (now() + interval '14 days');

create table if not exists public.join_attempts (
  user_id uuid primary key references auth.users (id) on delete cascade,
  failed_count integer not null default 0,
  window_started_at timestamptz not null default now()
);

alter table public.join_attempts enable row level security;
revoke all on public.join_attempts from anon, authenticated;

-- Reports of diary content the other parent can see. Only the reporter can read their own rows.
create table if not exists public.content_reports (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets (id) on delete cascade,
  entry_id uuid not null references public.entries (id) on delete cascade,
  reporter_user_id uuid not null references auth.users (id) on delete cascade,
  reason text not null check (reason in ('inappropriate', 'harassment', 'spam', 'other')),
  status text not null default 'open' check (status in ('open', 'actioned', 'dismissed')),
  created_at timestamptz not null default now()
);

create index if not exists content_reports_status_idx on public.content_reports (status, created_at desc);

alter table public.content_reports enable row level security;
revoke all on public.content_reports from anon, authenticated;
grant select on public.content_reports to authenticated;

drop policy if exists "Parents can see their own reports" on public.content_reports;
create policy "Parents can see their own reports" on public.content_reports
  for select to authenticated using (reporter_user_id = (select auth.uid()));

-- Entries a parent has hidden after reporting them.
create table if not exists public.hidden_entries (
  user_id uuid not null references auth.users (id) on delete cascade,
  entry_id uuid not null references public.entries (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, entry_id)
);

alter table public.hidden_entries enable row level security;
revoke all on public.hidden_entries from anon, authenticated;
grant select, insert, delete on public.hidden_entries to authenticated;

drop policy if exists "Parents can see what they hid" on public.hidden_entries;
create policy "Parents can see what they hid" on public.hidden_entries
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "Parents can hide an entry" on public.hidden_entries;
create policy "Parents can hide an entry" on public.hidden_entries
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.entries
      where entries.id = hidden_entries.entry_id and public.is_parent_of(entries.pet_id)
    )
  );
drop policy if exists "Parents can unhide an entry" on public.hidden_entries;
create policy "Parents can unhide an entry" on public.hidden_entries
  for delete to authenticated using (user_id = (select auth.uid()));

-- Recreate join_pet with expiry and rate limits.
-- Failed guesses return NULL instead of raising, so the attempt counter is committed.
-- The app treats a null result as a wrong or expired code.
create or replace function public.join_pet(code text, parent_name text, parent_nickname text)
returns public.pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id constant uuid := auth.uid();
  target_pet public.pets;
  attempt public.join_attempts;
  cleaned_code constant text := upper(regexp_replace(code, '[^A-Za-z0-9]', '', 'g'));
begin
  if current_user_id is null then
    raise exception 'not_signed_in';
  end if;

  select * into attempt from public.join_attempts where join_attempts.user_id = current_user_id;
  if found then
    if attempt.window_started_at < now() - interval '1 hour' then
      update public.join_attempts
        set failed_count = 0, window_started_at = now()
        where join_attempts.user_id = current_user_id;
    elsif attempt.failed_count >= 8 then
      raise exception 'too_many_attempts';
    end if;
  end if;

  select * into target_pet from public.pets
    where pets.invite_code = cleaned_code
    for update;
  if not found then
    insert into public.join_attempts (user_id, failed_count, window_started_at)
      values (current_user_id, 1, now())
      on conflict (user_id) do update
        set failed_count = public.join_attempts.failed_count + 1;
    return null;
  end if;
  if exists (select 1 from public.parents where parents.pet_id = target_pet.id and parents.user_id = current_user_id) then
    return target_pet;
  end if;
  if exists (select 1 from public.parents where parents.user_id = current_user_id) then
    raise exception 'already_in_family';
  end if;
  if (select count(*) from public.parents where parents.pet_id = target_pet.id) >= 2 then
    raise exception 'family_full';
  end if;
  if target_pet.invite_expires_at <= now() then
    insert into public.join_attempts (user_id, failed_count, window_started_at)
      values (current_user_id, 1, now())
      on conflict (user_id) do update
        set failed_count = public.join_attempts.failed_count + 1;
    return null;
  end if;

  insert into public.parents (pet_id, user_id, name, nickname)
    values (target_pet.id, current_user_id, btrim(parent_name), btrim(parent_nickname));
  delete from public.join_attempts where join_attempts.user_id = current_user_id;
  return target_pet;
end;
$$;

-- Issues a fresh invite code when the second seat is empty (expired or after someone left).
create or replace function public.refresh_invite_code()
returns public.pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id constant uuid := auth.uid();
  target_pet public.pets;
begin
  if current_user_id is null then
    raise exception 'not_signed_in';
  end if;

  select pets.* into target_pet
    from public.pets
    join public.parents on parents.pet_id = pets.id
    where parents.user_id = current_user_id
    for update of pets;
  if not found then
    raise exception 'not_in_family';
  end if;
  if (select count(*) from public.parents where parents.pet_id = target_pet.id) >= 2 then
    raise exception 'family_full';
  end if;

  update public.pets
    set invite_code = public.generate_invite_code(),
        invite_expires_at = now() + interval '14 days'
    where pets.id = target_pet.id
    returning * into target_pet;
  return target_pet;
end;
$$;

-- Records a report and hides the entry for the reporter.
create or replace function public.report_entry(target_entry_id uuid, report_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id constant uuid := auth.uid();
  target_entry public.entries;
begin
  if current_user_id is null then
    raise exception 'not_signed_in';
  end if;
  if report_reason not in ('inappropriate', 'harassment', 'spam', 'other') then
    raise exception 'invalid_reason';
  end if;

  select * into target_entry from public.entries where entries.id = target_entry_id;
  if not found or not public.is_parent_of(target_entry.pet_id) then
    raise exception 'not_found';
  end if;

  insert into public.content_reports (pet_id, entry_id, reporter_user_id, reason)
    values (target_entry.pet_id, target_entry.id, current_user_id, report_reason);
  insert into public.hidden_entries (user_id, entry_id)
    values (current_user_id, target_entry.id)
    on conflict do nothing;
end;
$$;

-- Leaves the family without deleting the anonymous account. The remaining parent keeps the diary.
create or replace function public.leave_family()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id constant uuid := auth.uid();
  membership public.parents;
  remaining integer;
begin
  if current_user_id is null then
    raise exception 'not_signed_in';
  end if;

  select * into membership from public.parents where parents.user_id = current_user_id;
  if not found then
    return;
  end if;

  delete from public.parents where parents.id = membership.id;
  select count(*) into remaining from public.parents where parents.pet_id = membership.pet_id;
  if remaining = 0 then
    delete from storage.objects
      where bucket_id = 'photos' and name like membership.pet_id::text || '/%';
    delete from public.pets where pets.id = membership.pet_id;
  else
    update public.pets
      set invite_code = public.generate_invite_code(),
          invite_expires_at = now() + interval '14 days'
      where pets.id = membership.pet_id;
  end if;

  delete from public.device_tokens where device_tokens.user_id = current_user_id;
end;
$$;

-- Deletes this person's account and the data only they own. Required by App Store Guideline 5.1.1(v).
create or replace function public.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id constant uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'not_signed_in';
  end if;

  perform public.leave_family();
  delete from public.hidden_entries where hidden_entries.user_id = current_user_id;
  delete from public.content_reports where content_reports.reporter_user_id = current_user_id;
  delete from public.join_attempts where join_attempts.user_id = current_user_id;
  delete from public.device_tokens where device_tokens.user_id = current_user_id;
  delete from auth.users where users.id = current_user_id;
end;
$$;

-- Admin takedown: run in the SQL editor as the project owner after reviewing an open report.
-- Example: select public.takedown_reported_entry('00000000-0000-0000-0000-000000000000');
create or replace function public.takedown_reported_entry(target_entry_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_entry public.entries;
begin
  select * into target_entry from public.entries where entries.id = target_entry_id;
  if not found then
    raise exception 'not_found';
  end if;

  if target_entry.photo_path is not null then
    delete from storage.objects
      where bucket_id = 'photos' and name = target_entry.photo_path;
  end if;
  delete from public.entries where entries.id = target_entry.id;
  update public.content_reports
    set status = 'actioned'
    where content_reports.entry_id = target_entry_id and content_reports.status = 'open';
end;
$$;

revoke execute on function public.join_pet(text, text, text) from public, anon;
revoke execute on function public.refresh_invite_code() from public, anon;
revoke execute on function public.report_entry(uuid, text) from public, anon;
revoke execute on function public.leave_family() from public, anon;
revoke execute on function public.delete_account() from public, anon;
revoke execute on function public.takedown_reported_entry(uuid) from public, anon, authenticated;

grant execute on function public.join_pet(text, text, text) to authenticated;
grant execute on function public.refresh_invite_code() to authenticated;
grant execute on function public.report_entry(uuid, text) to authenticated;
grant execute on function public.leave_family() to authenticated;
grant execute on function public.delete_account() to authenticated;
grant execute on function public.takedown_reported_entry(uuid) to service_role;
