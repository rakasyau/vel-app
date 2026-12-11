-- Fix ambiguous RETURNS TABLE output variable vs column names in select_topic.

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
#variable_conflict use_column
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

  insert into public.session_topics as st (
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
  on conflict on constraint session_topics_pkey do update
    set step = excluded.step,
        hint_count = excluded.hint_count,
        message_count = excluded.message_count,
        completed_at = excluded.completed_at,
        last_activity = greatest(st.last_activity, excluded.last_activity);

  insert into public.session_topics (session_id, topic)
  values (v_session.id, v_target)
  on conflict on constraint session_topics_pkey do nothing;

  select *
    into v_next
    from public.session_topics st
   where st.session_id = v_session.id
     and st.topic = v_target;

  update public.sessions s
     set topic = v_next.topic,
         step = v_next.step,
         hint_count = v_next.hint_count,
         message_count = v_next.message_count,
         completed_at = v_next.completed_at,
         last_activity = now()
   where s.id = v_session.id;

  if v_session.topic <> v_target then
    insert into public.events (session_id, type, payload)
    values (v_session.id, 'topic_selected', jsonb_build_object('topic', v_target));
  end if;

  return query
    select v_session.id, v_next.topic, v_next.step, v_next.hint_count, v_next.message_count, v_next.completed_at;
end;
$$;
