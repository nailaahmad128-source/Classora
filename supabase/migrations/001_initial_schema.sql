-- Classora initial schema for Supabase. Apply in the Supabase SQL Editor.
-- This migration uses helper functions to avoid recursive RLS policy checks.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'student' check (role in ('student','teacher','academy','admin')),
  avatar_url text,
  preferred_language text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 120),
  subject text not null default 'General',
  join_code text unique not null default upper(substr(encode(gen_random_bytes(8), 'hex'), 1, 10)),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.class_members (
  class_id uuid not null references public.classes(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  member_role text not null default 'student' check (member_role in ('teacher','student')),
  joined_at timestamptz not null default now(),
  primary key (class_id, user_id)
);

create table if not exists public.class_messages (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 10000),
  created_at timestamptz not null default now()
);

create table if not exists public.class_documents (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id) on delete cascade,
  file_name text not null,
  storage_path text not null,
  mime_type text not null default 'application/pdf',
  created_at timestamptz not null default now()
);

create table if not exists public.board_events (
  id bigint generated always as identity primary key,
  class_id uuid not null references public.classes(id) on delete cascade,
  actor_id uuid not null references public.profiles(id) on delete cascade,
  event jsonb not null,
  created_at timestamptz not null default now()
);

create index if not exists classes_owner_id_idx on public.classes(owner_id);
create index if not exists class_members_user_id_idx on public.class_members(user_id);
create index if not exists class_messages_class_created_idx on public.class_messages(class_id, created_at desc);
create index if not exists class_documents_class_created_idx on public.class_documents(class_id, created_at desc);
create index if not exists board_events_class_id_idx on public.board_events(class_id, id);

-- Create a profile automatically when a user signs up through Supabase Auth.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Security-definer helpers prevent recursive membership-policy evaluation.
create or replace function public.is_class_member(target_class uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.class_members m
    where m.class_id = target_class and m.user_id = (select auth.uid())
  );
$$;

create or replace function public.is_class_owner(target_class uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.classes c
    where c.id = target_class and c.owner_id = (select auth.uid())
  );
$$;

create or replace function public.is_class_teacher(target_class uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.class_members m
    where m.class_id = target_class
      and m.user_id = (select auth.uid())
      and m.member_role = 'teacher'
  );
$$;

revoke all on function public.is_class_member(uuid) from public;
revoke all on function public.is_class_owner(uuid) from public;
revoke all on function public.is_class_teacher(uuid) from public;
grant execute on function public.is_class_member(uuid) to authenticated;
grant execute on function public.is_class_owner(uuid) to authenticated;
grant execute on function public.is_class_teacher(uuid) to authenticated;

-- Automatically add the class creator as its teacher/member.
create or replace function public.add_class_owner_as_teacher()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.class_members (class_id, user_id, member_role)
  values (new.id, new.owner_id, 'teacher')
  on conflict (class_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_class_created_add_owner on public.classes;
create trigger on_class_created_add_owner
after insert on public.classes
for each row execute procedure public.add_class_owner_as_teacher();

alter table public.profiles enable row level security;
alter table public.classes enable row level security;
alter table public.class_members enable row level security;
alter table public.class_messages enable row level security;
alter table public.class_documents enable row level security;
alter table public.board_events enable row level security;

-- Make policy creation repeatable when this schema is re-applied.
drop policy if exists "Authenticated users can view profiles" on public.profiles;
drop policy if exists "Class owners can insert classes" on public.classes;
drop policy if exists "Owners and members can read classes" on public.classes;
drop policy if exists "Class owners can update classes" on public.classes;
drop policy if exists "Class owners can delete classes" on public.classes;
drop policy if exists "Class members can view class roster" on public.class_members;
drop policy if exists "Class owners can add members" on public.class_members;
drop policy if exists "Class owners can update memberships" on public.class_members;
drop policy if exists "Class owners can remove members" on public.class_members;
drop policy if exists "Teachers can add documents" on public.class_documents;
drop policy if exists "Teachers can delete documents" on public.class_documents;
drop policy if exists "Members can add board events" on public.board_events;

-- Profiles: authenticated users can view basic profiles; users edit only themselves.
drop policy if exists "Users can read own profile" on public.profiles;
drop policy if exists "Users can insert own profile" on public.profiles;
drop policy if exists "Users can update own profile" on public.profiles;
create policy "Authenticated users can view profiles" on public.profiles
for select to authenticated using (true);
create policy "Users can insert own profile" on public.profiles
for insert to authenticated with check ((select auth.uid()) = id);
create policy "Users can update own profile" on public.profiles
for update to authenticated using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

-- Classes: owners manage their classes; members can read their class.
drop policy if exists "Class owners can manage classes" on public.classes;
create policy "Class owners can insert classes" on public.classes
for insert to authenticated with check ((select auth.uid()) = owner_id);
create policy "Owners and members can read classes" on public.classes
for select to authenticated using (owner_id = (select auth.uid()) or public.is_class_member(id));
create policy "Class owners can update classes" on public.classes
for update to authenticated using (owner_id = (select auth.uid()))
with check (owner_id = (select auth.uid()));
create policy "Class owners can delete classes" on public.classes
for delete to authenticated using (owner_id = (select auth.uid()));

-- Membership: members see classmates; only class owner can add/remove members.
drop policy if exists "Members can read memberships" on public.class_members;
create policy "Class members can view class roster" on public.class_members
for select to authenticated using (public.is_class_member(class_id) or public.is_class_owner(class_id));
create policy "Class owners can add members" on public.class_members
for insert to authenticated with check (public.is_class_owner(class_id));
create policy "Class owners can update memberships" on public.class_members
for update to authenticated using (public.is_class_owner(class_id))
with check (public.is_class_owner(class_id));
create policy "Class owners can remove members" on public.class_members
for delete to authenticated using (public.is_class_owner(class_id));

-- Messages: only members can read; sender must be the current user and a member.
drop policy if exists "Members can read class messages" on public.class_messages;
drop policy if exists "Members can send class messages" on public.class_messages;
create policy "Members can read class messages" on public.class_messages
for select to authenticated using (public.is_class_member(class_id));
create policy "Members can send class messages" on public.class_messages
for insert to authenticated with check (
  sender_id = (select auth.uid()) and public.is_class_member(class_id)
);

-- Documents: members can read; only owner/teacher can add or remove documents.
drop policy if exists "Members can read documents" on public.class_documents;
create policy "Members can read documents" on public.class_documents
for select to authenticated using (public.is_class_member(class_id));
create policy "Teachers can add documents" on public.class_documents
for insert to authenticated with check (
  uploaded_by = (select auth.uid()) and public.is_class_teacher(class_id)
);
create policy "Teachers can delete documents" on public.class_documents
for delete to authenticated using (public.is_class_teacher(class_id));

-- Board events: class members can view; class members can draw in the shared room.
drop policy if exists "Members can read board events" on public.board_events;
create policy "Members can read board events" on public.board_events
for select to authenticated using (public.is_class_member(class_id));
create policy "Members can add board events" on public.board_events
for insert to authenticated with check (
  actor_id = (select auth.uid()) and public.is_class_member(class_id)
);

-- Enable Realtime for chat and board events when the publication is present.
do $$
begin
  alter publication supabase_realtime add table public.class_messages;
exception when duplicate_object then null;
when undefined_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.board_events;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
