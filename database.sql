-- ============================================================================
-- Vistula Task Manager (Extended) - database schema
-- Run once in the Supabase SQL Editor of a NEW, separate demonstration project.
-- Relationship: owners (1) ---< categories (many) ---< tasks (many)
-- (existing projects: run migration_owners.sql instead of this file)
-- ============================================================================

-- 0. Owners: every owner has their own task manager ------------------------
create table if not exists public.owners (
  id   bigint generated always as identity primary key,
  name text   not null check (length(btrim(name)) between 1 and 50)
);
create unique index if not exists owners_name_unique on public.owners (lower(btrim(name)));

-- 1. Parent table ------------------------------------------------------------
create table if not exists public.categories (
  id   bigint generated always as identity primary key,
  owner_id bigint not null references public.owners (id) on update cascade on delete cascade,
  name text   not null check (length(btrim(name)) between 1 and 50)
);

-- Category names are unique, ignoring upper/lower case ("work" = "Work").
create unique index if not exists categories_owner_name_unique
  on public.categories (owner_id, lower(btrim(name)));

-- 2. Child table -------------------------------------------------------------
create table if not exists public.tasks (
  id          bigint  generated always as identity primary key,
  title       text    not null check (length(btrim(title)) between 1 and 200),
  description text,
  completed   boolean not null default false,
  owner_id    bigint  not null references public.owners (id) on update cascade on delete cascade,
  category_id bigint  not null
              references public.categories (id)
              on update cascade
              on delete restrict   -- a category that still has tasks cannot be deleted
);

-- Foreign-key columns are not indexed automatically in PostgreSQL.
-- The index speeds up GET /tasks?category_id=eq.N and the category join.
create index if not exists tasks_category_id_idx on public.tasks (category_id);
create index if not exists tasks_completed_idx   on public.tasks (completed);
create index if not exists tasks_owner_id_idx    on public.tasks (owner_id);
create index if not exists categories_owner_id_idx on public.categories (owner_id);

-- 3. Row Level Security ------------------------------------------------------
-- The browser uses only the public "anon" key, so RLS decides what it may do.
-- This is a demonstration database without user accounts, so anonymous users
-- get exactly the operations the application needs - and nothing more.
alter table public.owners     enable row level security;
alter table public.categories enable row level security;
alter table public.tasks      enable row level security;

drop policy if exists "owners: anyone can read"   on public.owners;
drop policy if exists "owners: anyone can create" on public.owners;
drop policy if exists "owners: anyone can update" on public.owners;
drop policy if exists "owners: anyone can delete" on public.owners;
drop policy if exists "categories: anyone can read"   on public.categories;
drop policy if exists "categories: anyone can create" on public.categories;
drop policy if exists "categories: anyone can update" on public.categories;
drop policy if exists "categories: anyone can delete" on public.categories;
drop policy if exists "tasks: anyone can read"        on public.tasks;
drop policy if exists "tasks: anyone can create"      on public.tasks;
drop policy if exists "tasks: anyone can update"      on public.tasks;
drop policy if exists "tasks: anyone can delete"      on public.tasks;

create policy "owners: anyone can read"   on public.owners for select to anon using (true);
create policy "owners: anyone can create" on public.owners for insert to anon with check (true);
create policy "owners: anyone can update" on public.owners for update to anon using (true) with check (true);
create policy "owners: anyone can delete" on public.owners for delete to anon using (true);

create policy "categories: anyone can read"   on public.categories for select to anon using (true);
create policy "categories: anyone can create" on public.categories for insert to anon with check (true);
create policy "categories: anyone can update" on public.categories for update to anon using (true) with check (true);
create policy "categories: anyone can delete" on public.categories for delete to anon using (true);
-- (Deleting is still blocked by the foreign key while tasks use the category.)

create policy "tasks: anyone can read"   on public.tasks for select to anon using (true);
create policy "tasks: anyone can create" on public.tasks for insert to anon with check (true);
create policy "tasks: anyone can update" on public.tasks for update to anon using (true) with check (true);
create policy "tasks: anyone can delete" on public.tasks for delete to anon using (true);

grant usage on schema public to anon;
grant select, insert, update, delete  on public.owners     to anon;
grant select, insert, update, delete  on public.categories to anon;
grant select, insert, update, delete  on public.tasks      to anon;
-- Identity columns need their sequences for INSERT to work.
grant usage, select on all sequences in schema public to anon;

-- 4. Sample data (fresh tables: ids start at 1) ------------------------------
insert into public.owners (name) values ('Ominakavsar');  -- id 1

insert into public.categories (owner_id, name) values
  (1, 'University'),   -- id 1
  (1, 'Work'),         -- id 2
  (1, 'Personal')      -- id 3
on conflict do nothing;

insert into public.tasks (owner_id, title, description, completed, category_id) values
  (1, 'Finish Operating Systems report', 'Weeks 1-4 tasks for the Security in OS course', false, 1),
  (1, 'Prepare Team Project demo',       'Deploy to GitHub Pages and test the REST calls',  false, 1),
  (1, 'Submit lab 3',                    null,                                              true,  1),
  (1, 'Reply to client emails',          null,                                              false, 2),
  (1, 'Book dentist appointment',        'Call before Friday',                              false, 3),
  (1, 'Buy groceries',                   null,                                              true,  3);

-- 5. Useful checks -----------------------------------------------------------
-- select t.id, t.title, t.completed, c.name as category
--   from public.tasks t join public.categories c on c.id = t.category_id
--  order by t.id;
