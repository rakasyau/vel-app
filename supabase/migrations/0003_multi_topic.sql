-- VEL additive multi-topic support (zero breaking changes, zero drops).
-- Enables one student session to switch cleanly between multiple geometry
-- missions while keeping per-topic Polya step, hints, messages, and completion.

alter table public.sessions
  add column if not exists topic text not null default 'kampung_naga';

alter table public.messages
  add column if not exists topic text not null default 'kampung_naga';

create index if not exists messages_session_topic_idx
  on public.messages (session_id, topic, created_at);

create table if not exists public.session_topics (
  session_id uuid not null references public.sessions (id) on delete cascade,
  topic text not null,
  step integer not null default 1,
  hint_count integer not null default 0,
  message_count integer not null default 0,
  completed_at timestamptz,
  last_activity timestamptz not null default now(),
  constraint session_topics_step_range check (step between 1 and 4),
  constraint session_topics_hint_nonneg check (hint_count >= 0),
  constraint session_topics_msg_nonneg check (message_count >= 0),
  primary key (session_id, topic)
);

alter table public.session_topics enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
     where schemaname = 'public'
       and tablename = 'session_topics'
       and policyname = 'session_topics_read_own_or_teacher'
  ) then
    create policy session_topics_read_own_or_teacher on public.session_topics
      for select to authenticated
      using (
        exists (
          select 1
            from public.sessions s
           where s.id = session_topics.session_id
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
  end if;
end
$$;

grant select on public.session_topics to authenticated;
grant all on public.session_topics to service_role;

insert into public.session_topics (
  session_id, topic, step, hint_count, message_count, completed_at, last_activity
)
select
  s.id, s.topic, s.step, s.hint_count, s.message_count, s.completed_at, s.last_activity
from public.sessions s
on conflict (session_id, topic) do nothing;

create or replace function public.select_topic(
  p_session_id uuid,
  p_topic text
)
returns table (
  session_id uuid,
  topic text,
  step integer,
  hint_count integer,
  message_count integer,
  completed_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_session public.sessions%rowtype;
  v_target text;
  v_next public.session_topics%rowtype;
begin
  if v_uid is null then
    raise exception 'not_authenticated' using errcode = 'P0001';
  end if;

  v_target := lower(btrim(coalesce(p_topic, 'kampung_naga')));
  if v_target not in ('kampung_naga', 'pendopo_joglo', 'candi_borobudur', 'bedug_tabung') then
    raise exception 'invalid_topic' using errcode = 'P0001';
  end if;

  select * into v_session from public.sessions where id = p_session_id;
  if not found then
    raise exception 'session_not_found' using errcode = 'P0001';
  end if;
  if v_session.user_id <> v_uid then
    raise exception 'forbidden' using errcode = 'P0001';
  end if;

  -- Save current topic snapshot before switching.
  insert into public.session_topics (
    session_id, topic, step, hint_count, message_count, completed_at, last_activity
  )
  values (
    v_session.id,
    v_session.topic,
    v_session.step,
    v_session.hint_count,
    v_session.message_count,
    v_session.completed_at,
    v_session.last_activity
  )
  on conflict (session_id, topic) do update
    set step = excluded.step,
        hint_count = excluded.hint_count,
        message_count = excluded.message_count,
        completed_at = excluded.completed_at,
        last_activity = greatest(public.session_topics.last_activity, excluded.last_activity);

  -- Ensure target topic row exists.
  insert into public.session_topics (session_id, topic)
  values (v_session.id, v_target)
  on conflict (session_id, topic) do nothing;

  select *
    into v_next
    from public.session_topics st
   where st.session_id = v_session.id
     and st.topic = v_target;

  update public.sessions
     set topic = v_next.topic,
         step = v_next.step,
         hint_count = v_next.hint_count,
         message_count = v_next.message_count,
         completed_at = v_next.completed_at,
         last_activity = now()
   where id = v_session.id;

  if v_session.topic <> v_target then
    insert into public.events (session_id, type, payload)
    values (v_session.id, 'topic_selected', jsonb_build_object('topic', v_target));
  end if;

  return query
    select v_session.id, v_next.topic, v_next.step, v_next.hint_count, v_next.message_count, v_next.completed_at;
end;
$$;

revoke all on function public.select_topic(uuid, text) from public;
grant execute on function public.select_topic(uuid, text) to authenticated;
