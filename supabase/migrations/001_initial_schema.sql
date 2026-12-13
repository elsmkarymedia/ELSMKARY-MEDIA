-- ELSMKARY MEDIA: initial production data model
-- Apply in Supabase SQL Editor after creating a Supabase project.
-- First admin is promoted manually using the bootstrap query in docs/backend-setup.md.

create extension if not exists pgcrypto;

do $$ begin
  create type public.app_role as enum ('owner','admin','manager','staff','client');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.request_status as enum ('new','reviewing','quoted','approved','in_progress','completed','cancelled');
exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  role public.app_role not null default 'client',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  company_name text,
  phone text,
  email text,
  country text not null default 'Egypt',
  notes text,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  client_name text not null,
  company_name text,
  phone text,
  country text not null default 'Egypt',
  service_name text not null,
  budget_range text,
  details text not null,
  status public.request_status not null default 'new',
  assigned_to uuid references public.profiles(id) on delete set null,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  client_id uuid references public.clients(id) on delete set null,
  name text not null,
  service_name text,
  description text,
  status text not null default 'planning' check (status in ('planning','active','on_hold','completed','cancelled')),
  start_date date,
  due_date date,
  budget numeric(12,2),
  currency text not null default 'EGP',
  manager_id uuid references public.profiles(id) on delete set null,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.project_tasks (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'todo' check (status in ('todo','doing','review','done')),
  assigned_to uuid references public.profiles(id) on delete set null,
  due_date date,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.activity_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists clients_phone_idx on public.clients(phone);
create index if not exists requests_status_created_idx on public.service_requests(status, created_at desc);
create index if not exists requests_assigned_idx on public.service_requests(assigned_to);
create index if not exists projects_status_idx on public.projects(status);
create index if not exists tasks_project_status_idx on public.project_tasks(project_id, status);
create index if not exists logs_created_idx on public.activity_logs(created_at desc);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end;
$$;

do $$ declare t text; begin
  foreach t in array array['profiles','clients','service_requests','projects','project_tasks'] loop
    execute format('drop trigger if exists set_updated_at on public.%I', t);
    execute format('create trigger set_updated_at before update on public.%I for each row execute function public.set_updated_at()', t);
  end loop;
end $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), 'client')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.current_app_role()
returns public.app_role language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid() and is_active = true
$$;

create or replace function public.is_internal_user()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.current_app_role() in ('owner','admin','manager','staff'), false)
$$;

create or replace function public.is_admin_or_owner()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.current_app_role() in ('owner','admin'), false)
$$;

alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.service_requests enable row level security;
alter table public.projects enable row level security;
alter table public.project_tasks enable row level security;
alter table public.activity_logs enable row level security;

-- Profiles: team can view team profiles; each user can view their own.
drop policy if exists "profiles_select_team_or_self" on public.profiles;
create policy "profiles_select_team_or_self" on public.profiles for select to authenticated
using (id = auth.uid() or public.is_internal_user());

drop policy if exists "profiles_update_admin" on public.profiles;
create policy "profiles_update_admin" on public.profiles for update to authenticated
using (public.is_admin_or_owner()) with check (public.is_admin_or_owner());

-- Clients: internal staff can manage CRM records.
drop policy if exists "clients_internal_all" on public.clients;
create policy "clients_internal_all" on public.clients for all to authenticated
using (public.is_internal_user()) with check (public.is_internal_user());

-- Service requests: signed-in internal team can view/manage all; clients can create and view only their own requests.
drop policy if exists "requests_internal_all" on public.service_requests;
create policy "requests_internal_all" on public.service_requests for all to authenticated
using (public.is_internal_user()) with check (public.is_internal_user());

drop policy if exists "requests_client_insert" on public.service_requests;
create policy "requests_client_insert" on public.service_requests for insert to authenticated
with check (created_by = auth.uid() and public.current_app_role() = 'client');

drop policy if exists "requests_client_select_own" on public.service_requests;
create policy "requests_client_select_own" on public.service_requests for select to authenticated
using (created_by = auth.uid() and public.current_app_role() = 'client');

-- Projects and tasks: internal users only.
drop policy if exists "projects_internal_all" on public.projects;
create policy "projects_internal_all" on public.projects for all to authenticated
using (public.is_internal_user()) with check (public.is_internal_user());

drop policy if exists "tasks_internal_all" on public.project_tasks;
create policy "tasks_internal_all" on public.project_tasks for all to authenticated
using (public.is_internal_user()) with check (public.is_internal_user());

-- Audit log: internal users may read; inserts require authenticated actor matching current user.
drop policy if exists "logs_internal_select" on public.activity_logs;
create policy "logs_internal_select" on public.activity_logs for select to authenticated
using (public.is_internal_user());

drop policy if exists "logs_internal_insert" on public.activity_logs;
create policy "logs_internal_insert" on public.activity_logs for insert to authenticated
with check (actor_id = auth.uid() and public.is_internal_user());

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.clients to authenticated;
grant select, insert, update, delete on public.service_requests to authenticated;
grant select, insert, update, delete on public.projects to authenticated;
grant select, insert, update, delete on public.project_tasks to authenticated;
grant select, insert on public.activity_logs to authenticated;
