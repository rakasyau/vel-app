-- VEL MVP schema
-- Virtual Ethnomathematics Laboratory
-- Run this migration in the Supabase project.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references auth.users (id) on delete cascade,
  code text not null unique,
  name text not null,
  created_at timestamptz not null default now(),
  constraint classes_code_format check (code ~ '^[A-Z0-9]{5,8}$'),
  constraint classes_name_len check (char_length(name) between 1 and 120)
);

create table if not exists public.sessions (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  alias text not null,
  step integer not null default 1,
  hint_count integer not null default 0,
  message_count integer not null default 0,
  completed_at timestamptz,
  last_activity timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint sessions_step_range check (step between 1 and 4),
  constraint sessions_hint_count_nonnegative check (hint_count >= 0),
  constraint sessions_message_count_nonnegative check (message_count >= 0),
  constraint sessions_alias_len check (char_length(alias) between 1 and 24)
);

create unique index if not exists sessions_class_alias_uniq
  on public.sessions (class_id, lower(alias));
create index if not exists sessions_class_idx on public.sessions (class_id);
create index if not exists sessions_user_idx on public.sessions (user_id);
create index if not exists sessions_last_activity_idx on public.sessions (last_activity desc);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.sessions (id) on delete cascade,
  role text not null,
  content text not null,
  step integer not null,
  kind text not null default 'chat',
  created_at timestamptz not null default now(),
  constraint messages_role_check check (role in ('student', 'tutor', 'system')),
  constraint messages_kind_check check (kind in ('chat', 'hint', 'system')),
  constraint messages_content_len check (char_length(content) between 1 and 2000),
  constraint messages_step_range check (step between 1 and 4)
);

create index if not exists messages_session_idx
  on public.messages (session_id, created_at);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.sessions (id) on delete cascade,
  type text not null,
  payload jsonb not null default '{}'::jsonb,
  client_event_id text,
  created_at timestamptz not null default now(),
  constraint events_type_len check (char_length(type) between 1 and 64)
);

create unique index if not exists events_client_event_uniq
  on public.events (session_id, client_event_id)
  where client_event_id is not null;
create index if not exists events_session_idx
  on public.events (session_id, created_at);

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------

alter table public.classes enable row level security;
alter table public.sessions enable row level security;
alter table public.messages enable row level security;
alter table public.events enable row level security;

drop policy if exists classes_teacher_select on public.classes;
create policy classes_teacher_select on public.classes
  for select to authenticated
  using (teacher_id = auth.uid());

drop policy if exists classes_teacher_insert on public.classes;
create policy classes_teacher_insert on public.classes
  for insert to authenticated
  with check (teacher_id = auth.uid());

drop policy if exists classes_teacher_update on public.classes;
create policy classes_teacher_update on public.classes
  for update to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists classes_teacher_delete on public.classes;
create policy classes_teacher_delete on public.classes
  for delete to authenticated
  using (teacher_id = auth.uid());

-- Students may read only their own sessions. Teachers may read sessions in
-- classes they own. There is intentionally no INSERT/UPDATE/DELETE policy:
-- all writes go through SECURITY DEFINER functions or Edge Functions.
drop policy if exists sessions_read_own_or_teacher on public.sessions;
create policy sessions_read_own_or_teacher on public.sessions
  for select to authenticated
  using (
    user_id = auth.uid()
    or exists (
      select 1
      from public.classes c
      where c.id = sessions.class_id
        and c.teacher_id = auth.uid()
    )
  );

drop policy if exists messages_read_own_or_teacher on public.messages;
create policy messages_read_own_or_teacher on public.messages
  for select to authenticated
  using (
    exists (
      select 1
      from public.sessions s
      where s.id = messages.session_id
        and (
          s.user_id = auth.uid()
          or exists (
            select 1
            from public.classes c
            where c.id = s.class_id
              and c.teacher_id = auth.uid()
          )
        )
    )
  );

drop policy if exists events_read_own_or_teacher on public.events;
create policy events_read_own_or_teacher on public.events
  for select to authenticated
  using (
    exists (
      select 1
      from public.sessions s
      where s.id = events.session_id
        and (
          s.user_id = auth.uid()
          or exists (
            select 1
            from public.classes c
            where c.id = s.class_id
              and c.teacher_id = auth.uid()
          )
        )
    )
  );

-- ---------------------------------------------------------------------------
-- RPC: join a class
-- ---------------------------------------------------------------------------

create or replace function public.join_class(p_code text, p_alias text)
returns table (
  session_id uuid,
  alias text,
  step integer,
  hint_count integer,
  message_count integer,
  completed_at timestamptz,
  class_id uuid,
  class_name text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_class public.classes%rowtype;
  v_session public.sessions%rowtype;
  v_alias text;
  v_base text;
  v_suffix integer := 1;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  v_alias := btrim(coalesce(p_alias, ''));
  if char_length(v_alias) < 1 or char_length(v_alias) > 24 then
    raise exception 'invalid_alias' using errcode = 'P0001';
  end if;

  select *
    into v_class
    from public.classes
   where upper(code) = upper(btrim(coalesce(p_code, '')))
   limit 1;

  if not found then
    raise exception 'invalid_code' using errcode = 'P0001';
  end if;

  v_base := v_alias;

  loop
    begin
      insert into public.sessions (class_id, user_id, alias)
      values (v_class.id, v_uid, v_alias)
      returning * into v_session;
      exit;
    exception
      when unique_violation then
        v_suffix := v_suffix + 1;
        v_alias := v_base || ' ' || v_suffix;
        if char_length(v_alias) > 24 then
          raise exception 'alias_taken' using errcode = 'P0001';
        end if;
    end;
  end loop;

  insert into public.events (session_id, type, payload)
  values (
    v_session.id,
    'join',
    jsonb_build_object('class_code', v_class.code)
  );

  return query
    select
      v_session.id,
      v_session.alias,
      v_session.step,
      v_session.hint_count,
      v_session.message_count,
      v_session.completed_at,
      v_class.id,
      v_class.name;
end;
$$;

revoke all on function public.join_class(text, text) from public;
grant execute on function public.join_class(text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Helper RPC: current session state (used after resume)
-- ---------------------------------------------------------------------------

create or replace function public.session_state(p_session_id uuid)
returns table (
  session_id uuid,
  alias text,
  step integer,
  hint_count integer,
  message_count integer,
  completed_at timestamptz,
  class_id uuid,
  class_name text,
  class_code text
)
language sql
security invoker
set search_path = public
as $$
  select
    s.id,
    s.alias,
    s.step,
    s.hint_count,
    s.message_count,
    s.completed_at,
    c.id,
    c.name,
    c.code
  from public.sessions s
  join public.classes c on c.id = s.class_id
  where s.id = p_session_id;
$$;

revoke all on function public.session_state(uuid) from public;
grant execute on function public.session_state(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Dashboard helper: class overview
-- ---------------------------------------------------------------------------

create or replace function public.class_overview(p_class_id uuid)
returns table (
  id uuid,
  alias text,
  step integer,
  hint_count integer,
  message_count integer,
  completed_at timestamptz,
  last_activity timestamptz,
  created_at timestamptz
)
language sql
security invoker
set search_path = public
as $$
  select
    s.id,
    s.alias,
    s.step,
    s.hint_count,
    s.message_count,
    s.completed_at,
    s.last_activity,
    s.created_at
  from public.sessions s
  where s.class_id = p_class_id
  order by s.last_activity desc;
$$;

revoke all on function public.class_overview(uuid) from public;
grant execute on function public.class_overview(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Explicit grants (RLS still applies)
-- ---------------------------------------------------------------------------

grant select on public.classes to authenticated;
grant select on public.sessions to authenticated;
grant select on public.messages to authenticated;
grant select on public.events to authenticated;
grant all on public.classes to service_role;
grant all on public.sessions to service_role;
grant all on public.messages to service_role;
grant all on public.events to service_role;
