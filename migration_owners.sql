-- ============================================================================
-- Migration: owners  (run ONCE in the Supabase SQL Editor of the existing project)
-- Every owner has their OWN task manager: own tasks and own categories.
--   owners (1) ---< categories (many) ---< tasks (many)
--   owners (1) ---< tasks (many)
-- Existing data is kept and assigned to the first owner "Ominakavsar".
-- Safe to run more than once.
-- ============================================================================

-- 1. Owners table ------------------------------------------------------------
create table if not exists public.owners (
  id   bigint generated always as identity primary key,
  name text   not null check (length(btrim(name)) between 1 and 50)
);
create unique index if not exists owners_name_unique
  on public.owners (lower(btrim(name)));

insert into public.owners (name) values ('Ominakavsar') on conflict do nothing;

-- 2. owner_id on categories and tasks ----------------------------------------
alter table public.categories add column if not exists owner_id bigint
  references public.owners (id) on update cascade on delete cascade;
alter table public.tasks add column if not exists owner_id bigint
  references public.owners (id) on update cascade on delete cascade;

-- existing rows belong to the first owner
update public.categories set owner_id = (select min(id) from public.owners) where owner_id is null;
update public.tasks      set owner_id = (select min(id) from public.owners) where owner_id is null;

alter table public.categories alter column owner_id set not null;
alter table public.tasks      alter column owner_id set not null;

-- 3. Category names are unique PER OWNER (two owners may both have "Work") ---
drop index if exists public.categories_name_unique;
create unique index if not exists categories_owner_name_unique
  on public.categories (owner_id, lower(btrim(name)));

create index if not exists categories_owner_id_idx on public.categories (owner_id);
create index if not exists tasks_owner_id_idx      on public.tasks (owner_id);

-- 4. Row Level Security for owners (same demo rules as the other tables) -----
alter table public.owners enable row level security;
drop policy if exists "owners: anyone can read"   on public.owners;
drop policy if exists "owners: anyone can create" on public.owners;
drop policy if exists "owners: anyone can update" on public.owners;
drop policy if exists "owners: anyone can delete" on public.owners;
create policy "owners: anyone can read"   on public.owners for select to anon using (true);
create policy "owners: anyone can create" on public.owners for insert to anon with check (true);
create policy "owners: anyone can update" on public.owners for update to anon using (true) with check (true);
create policy "owners: anyone can delete" on public.owners for delete to anon using (true);
grant select, insert, update, delete on public.owners to anon;
grant usage, select on all sequences in schema public to anon;

-- Check: select o.name, count(distinct c.id) categories, count(t.id) tasks
--   from owners o left join categories c on c.owner_id=o.id left join tasks t on t.owner_id=o.id group by o.name;
