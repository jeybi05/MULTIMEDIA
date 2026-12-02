begin;

create table ecosort_private.player_presence (
  player_id uuid not null references auth.users(id) on delete cascade,
  session_id uuid not null,
  online_until timestamptz not null,
  primary key (player_id, session_id)
);

alter table ecosort_private.player_presence enable row level security;
revoke all on table ecosort_private.player_presence from public, anon, authenticated;

create function public.ecosort_player_presence(foreground boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  actor_id uuid := auth.uid();
  auth_session_id uuid;
  observed_at timestamptz := clock_timestamp();
begin
  if foreground is null or not ecosort_private.active_player_session(actor_id)
      or not exists (select 1 from ecosort_private.player_roster r where r.id = actor_id) then
    raise exception 'Active player session required' using errcode = '42501';
  end if;
  auth_session_id := (auth.jwt()->>'session_id')::uuid;
  if foreground then
    delete from ecosort_private.player_presence p where p.player_id = actor_id
      and p.session_id <> auth_session_id and p.online_until <= observed_at;
    insert into ecosort_private.player_presence as p (player_id, session_id, online_until)
    values (actor_id, auth_session_id, observed_at + interval '75 seconds')
    on conflict (player_id, session_id) do update set online_until = excluded.online_until
    where p.online_until <= excluded.online_until - interval '15 seconds';
  else
    delete from ecosort_private.player_presence p
    where p.player_id = actor_id and p.session_id = auth_session_id;
  end if;
end;
$$;

revoke all on function public.ecosort_player_presence(boolean) from public, anon, authenticated;
grant execute on function public.ecosort_player_presence(boolean) to authenticated;

create or replace function public.ecosort_players_admin_roster()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object('players', coalesce((
    select jsonb_agg(ecosort_private.campaign_player_record(r.id, r.player) ||
      jsonb_build_object('displayName', i.display_name, 'avatarId', i.avatar_id,
        'ecoCoins', coalesce(w.balance, 0),
        'online', r.player->>'status' = 'active' and exists (
          select 1 from ecosort_private.player_presence p
          join auth.sessions s on s.id = p.session_id and s.user_id = p.player_id
          where p.player_id = r.id and p.online_until > now()
            and coalesce((to_jsonb(s)->>'not_after')::timestamptz > now(), true)
        )) order by r.id)
    from ecosort_private.player_roster r
    left join ecosort_private.player_identity i on i.player_id = r.id
    left join ecosort_private.eco_wallet w on w.player_id = r.id
  ), '[]'::jsonb), 'canExport', true);
end;
$$;

commit;
