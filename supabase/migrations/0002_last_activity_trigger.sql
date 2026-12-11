-- VEL follow-up migration: last_activity trigger + idempotent event index.
-- Note: demo class VEL123, demo teacher account, and 4 demo sessions were
-- seeded separately during initial setup.

create unique index if not exists events_session_client_uniq
  on public.events (session_id, client_event_id);

create or replace function public.touch_session_last_activity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.sessions
     set last_activity = greatest(last_activity, coalesce(new.created_at, now()))
   where id = new.session_id;
  return new;
end;
$$;

drop trigger if exists trg_messages_last_activity on public.messages;
create trigger trg_messages_last_activity
  after insert on public.messages
  for each row
  execute function public.touch_session_last_activity();

drop trigger if exists trg_events_last_activity on public.events;
create trigger trg_events_last_activity
  after insert on public.events
  for each row
  execute function public.touch_session_last_activity();
