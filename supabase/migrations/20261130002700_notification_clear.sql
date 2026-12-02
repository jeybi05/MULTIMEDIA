begin;

create table ecosort_private.notification_clears (
  account_id uuid not null references auth.users(id) on delete cascade,
  inbox text not null check (inbox in ('admin', 'player')),
  cleared_at timestamptz not null,
  primary key (account_id, inbox)
);

alter table ecosort_private.notification_clears enable row level security;
revoke all on ecosort_private.notification_clears from public, anon, authenticated;

create or replace function public.ecosort_notifications(inbox text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare
  account uuid := ecosort_private.require_inbox(inbox);
  cutoff timestamptz;
begin
  select c.cleared_at into cutoff
  from ecosort_private.notification_clears c
  where c.account_id = account and c.inbox = ecosort_notifications.inbox;

  return (
    select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at desc, v.id desc), '[]')
    from (
      select n.*, r.notification_id is not null as is_read
      from (
        select * from ecosort_private.inbox_rows(inbox, account)
        where created_at > coalesce(cutoff, '-infinity'::timestamptz)
        order by created_at desc, id desc limit 50
      ) n
      left join ecosort_private.notification_reads r on r.account_id = account
        and r.inbox = ecosort_notifications.inbox and r.notification_id = n.id
    ) v
  );
end;
$$;

create function public.ecosort_notifications_clear(inbox text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare account uuid := ecosort_private.require_inbox(inbox);
begin
  insert into ecosort_private.notification_clears as c (account_id, inbox, cleared_at)
  values (account, inbox, statement_timestamp())
  on conflict on constraint notification_clears_pkey
  do update set cleared_at = greatest(c.cleared_at, excluded.cleared_at);
  return public.ecosort_notifications(inbox);
end;
$$;

revoke all on function public.ecosort_notifications_clear(text) from public, anon, authenticated;
grant execute on function public.ecosort_notifications_clear(text) to authenticated;

commit;
