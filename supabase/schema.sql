-- SplitSplit Supabase Schema & Row Level Security
-- Run this entire script in the Supabase Dashboard -> SQL Editor -> New query.
--
-- Tip for quick team/demo testing:
-- Under Authentication -> Providers -> Email, consider disabling "Confirm email"
-- so newly signed-up teammates can sign in immediately without email verification.

-- 1. Tables

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  display_name text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.groups (
  id text primary key,
  owner_id uuid not null references auth.users(id),
  invite_code text unique not null,
  name text not null,
  flat_number text not null default '',
  description text not null default '',
  monthly_budget_uzs int not null default 0,
  member_count int not null default 1,
  total_spent_uzs int not null default 0,
  is_archived boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.group_members (
  id text primary key,
  group_id text not null references public.groups(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  name text not null,
  telegram_username text not null default '',
  room_note text not null default '',
  phone_note text not null default '',
  unique (group_id, user_id)
);

create table if not exists public.group_activity_logs (
  id text primary key,
  group_id text not null references public.groups(id) on delete cascade,
  message text not null,
  type text not null default 'group',
  timestamp timestamptz not null default now()
);

create table if not exists public.expenses (
  id text primary key,
  group_id text not null references public.groups(id) on delete cascade,
  title text not null,
  amount_uzs int not null check (amount_uzs > 0),
  category text not null,
  paid_by text not null,
  shared_with jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists public.repayments (
  id text primary key,
  group_id text not null references public.groups(id) on delete cascade,
  from_member_id text not null,
  to_member_id text not null,
  amount_uzs int not null check (amount_uzs > 0),
  method_note text not null default '',
  created_at timestamptz not null default now()
);

-- 2. Auto-create profile when a new auth user signs up

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  base_username text;
  final_username text;
  final_display_name text;
begin
  base_username := lower(trim(leading '@' from trim(coalesce(
    new.raw_user_meta_data->>'username',
    split_part(coalesce(new.email, new.id::text), '@', 1)
  ))));
  if base_username = '' then
    base_username := 'user_' || left(replace(new.id::text, '-', ''), 8);
  end if;

  final_username := base_username;
  if exists (select 1 from public.profiles where username = final_username) then
    final_username := base_username || '_' || left(replace(new.id::text, '-', ''), 4);
  end if;

  final_display_name := trim(coalesce(
    new.raw_user_meta_data->>'display_name',
    final_username
  ));
  if final_display_name = '' then
    final_display_name := final_username;
  end if;

  insert into public.profiles (id, username, display_name)
  values (new.id, final_username, final_display_name)
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 3. Membership helper & RPC functions

create or replace function public.is_group_member(gid text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.groups g
    where g.id = gid and g.owner_id = auth.uid()
  ) or exists (
    select 1 from public.group_members gm
    where gm.group_id = gid and gm.user_id = auth.uid()
  );
$$;

create or replace function public.join_group_by_code(code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  grp public.groups%rowtype;
  prof public.profiles%rowtype;
  new_count int;
begin
  if uid is null then
    raise exception 'You must be signed in to join a group';
  end if;

  select * into grp
  from public.groups
  where upper(invite_code) = upper(trim(code))
    and not is_archived
  limit 1;

  if not found then
    raise exception 'Group not found for that invite code';
  end if;

  select * into prof from public.profiles where id = uid;

  insert into public.group_members (id, group_id, user_id, name, telegram_username)
  values (
    grp.id || '__' || uid::text,
    grp.id,
    uid,
    coalesce(prof.display_name, 'Member'),
    coalesce(prof.username, '')
  )
  on conflict (group_id, user_id) do nothing;

  select count(*) into new_count
  from public.group_members
  where group_id = grp.id;

  update public.groups
  set member_count = greatest(new_count, 1)
  where id = grp.id
  returning * into grp;

  if found then
    insert into public.group_activity_logs (id, group_id, message, type, timestamp)
    values (
      'act-join-' || grp.id || '-' || extract(epoch from now())::bigint::text || '-' || left(uid::text, 6),
      grp.id,
      coalesce(prof.display_name, 'A user') || ' joined via invite code',
      'member',
      now()
    )
    on conflict (id) do nothing;
  end if;

  return to_jsonb(grp);
end;
$$;

create or replace function public.add_member_by_username(gid text, target_username text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  grp public.groups%rowtype;
  prof public.profiles%rowtype;
  clean_username text;
  member_row public.group_members%rowtype;
  new_count int;
begin
  if uid is null then
    raise exception 'You must be signed in';
  end if;

  select * into grp from public.groups where id = gid;
  if not found then
    raise exception 'Group not found';
  end if;

  if grp.owner_id <> uid then
    raise exception 'Only the group owner can add members';
  end if;

  clean_username := lower(trim(leading '@' from trim(target_username)));
  if clean_username = '' then
    raise exception 'Username cannot be empty';
  end if;

  select * into prof
  from public.profiles
  where lower(username) = clean_username
  limit 1;

  if not found then
    raise exception 'No user found with that username';
  end if;

  insert into public.group_members (id, group_id, user_id, name, telegram_username)
  values (
    gid || '__' || prof.id::text,
    gid,
    prof.id,
    prof.display_name,
    prof.username
  )
  on conflict (group_id, user_id) do nothing;

  select * into member_row
  from public.group_members
  where group_id = gid and user_id = prof.id;

  select count(*) into new_count
  from public.group_members
  where group_id = gid;

  update public.groups
  set member_count = greatest(new_count, 1)
  where id = gid;

  insert into public.group_activity_logs (id, group_id, message, type, timestamp)
  values (
    'act-add-' || gid || '-' || extract(epoch from now())::bigint::text || '-' || left(prof.id::text, 6),
    gid,
    prof.display_name || ' (@' || prof.username || ') was added by the group owner',
    'member',
    now()
  )
  on conflict (id) do nothing;

  return to_jsonb(member_row);
end;
$$;

create or replace function public.is_username_taken(target_username text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where lower(username) = lower(trim(leading '@' from trim(target_username)))
  );
$$;

grant execute on function public.is_username_taken(text) to anon, authenticated;
grant execute on function public.is_group_member(text) to authenticated;
grant execute on function public.join_group_by_code(text) to authenticated;
grant execute on function public.add_member_by_username(text, text) to authenticated;

-- 4. Row Level Security (RLS)

alter table public.profiles enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_activity_logs enable row level security;
alter table public.expenses enable row level security;
alter table public.repayments enable row level security;

-- profiles
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated" on public.profiles
  for select to authenticated using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (id = auth.uid());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- groups
drop policy if exists "groups_select_member" on public.groups;
create policy "groups_select_member" on public.groups
  for select to authenticated using (public.is_group_member(id));

drop policy if exists "groups_insert_owner" on public.groups;
create policy "groups_insert_owner" on public.groups
  for insert to authenticated with check (owner_id = auth.uid());

drop policy if exists "groups_update_member" on public.groups;
create policy "groups_update_member" on public.groups
  for update to authenticated using (public.is_group_member(id)) with check (public.is_group_member(id));

drop policy if exists "groups_delete_owner" on public.groups;
create policy "groups_delete_owner" on public.groups
  for delete to authenticated using (owner_id = auth.uid());

-- group_members
drop policy if exists "group_members_select_member" on public.group_members;
create policy "group_members_select_member" on public.group_members
  for select to authenticated using (public.is_group_member(group_id));

drop policy if exists "group_members_insert_member" on public.group_members;
create policy "group_members_insert_member" on public.group_members
  for insert to authenticated with check (public.is_group_member(group_id));

drop policy if exists "group_members_update_member" on public.group_members;
create policy "group_members_update_member" on public.group_members
  for update to authenticated using (public.is_group_member(group_id)) with check (public.is_group_member(group_id));

drop policy if exists "group_members_delete_owner_or_self" on public.group_members;
create policy "group_members_delete_owner_or_self" on public.group_members
  for delete to authenticated using (
    user_id = auth.uid()
    or exists (
      select 1 from public.groups g
      where g.id = group_members.group_id and g.owner_id = auth.uid()
    )
  );

-- group_activity_logs
drop policy if exists "group_activity_logs_select_member" on public.group_activity_logs;
create policy "group_activity_logs_select_member" on public.group_activity_logs
  for select to authenticated using (public.is_group_member(group_id));

drop policy if exists "group_activity_logs_insert_member" on public.group_activity_logs;
create policy "group_activity_logs_insert_member" on public.group_activity_logs
  for insert to authenticated with check (public.is_group_member(group_id));

-- expenses
drop policy if exists "expenses_select_member" on public.expenses;
create policy "expenses_select_member" on public.expenses
  for select to authenticated using (public.is_group_member(group_id));

drop policy if exists "expenses_insert_member" on public.expenses;
create policy "expenses_insert_member" on public.expenses
  for insert to authenticated with check (public.is_group_member(group_id));

drop policy if exists "expenses_update_member" on public.expenses;
create policy "expenses_update_member" on public.expenses
  for update to authenticated using (public.is_group_member(group_id)) with check (public.is_group_member(group_id));

drop policy if exists "expenses_delete_member" on public.expenses;
create policy "expenses_delete_member" on public.expenses
  for delete to authenticated using (public.is_group_member(group_id));

-- repayments (users can view group repayments, but only record/delete their own)
drop policy if exists "repayments_select_member" on public.repayments;
create policy "repayments_select_member" on public.repayments
  for select to authenticated using (public.is_group_member(group_id));

drop policy if exists "repayments_insert_own" on public.repayments;
create policy "repayments_insert_own" on public.repayments
  for insert to authenticated with check (
    public.is_group_member(group_id)
    and from_member_id = group_id || '__' || auth.uid()::text
  );

drop policy if exists "repayments_delete_own" on public.repayments;
create policy "repayments_delete_own" on public.repayments
  for delete to authenticated using (
    public.is_group_member(group_id)
    and from_member_id = group_id || '__' || auth.uid()::text
  );

-- 5. Realtime publication

do $$
begin
  alter publication supabase_realtime add table public.groups;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.group_members;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.group_activity_logs;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.expenses;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.repayments;
exception when duplicate_object then null;
end $$;
