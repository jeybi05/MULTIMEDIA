begin;

create table ecosort_private.player_identity (
  player_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 24),
  avatar_id text not null,
  revision integer not null default 1 check (revision >= 1),
  updated_at timestamptz not null default clock_timestamp()
);
alter table ecosort_private.player_identity enable row level security;
revoke all on ecosort_private.player_identity from public, anon, authenticated;
create index eco_ledger_player_recent on ecosort_private.eco_ledger (player_id, id desc);

create function public.ecosort_player_identity(expected_player uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  actor uuid := ecosort_private.require_eco_player(expected_player);
begin
  return (
    select jsonb_build_object(
      'displayName', i.display_name,
      'avatarId', i.avatar_id,
      'revision', coalesce(i.revision, 0),
      'username', case when u.raw_user_meta_data->>'username' ~ '^[A-Za-z0-9_]{3,32}$'
        then u.raw_user_meta_data->>'username' end
    )
    from auth.users u left join ecosort_private.player_identity i on i.player_id = u.id
    where u.id = actor
  );
end;
$$;

create function public.ecosort_player_identity_save(expected_player uuid, expected_revision integer,
    display_name text, avatar_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := ecosort_private.require_eco_player(expected_player);
  clean text := btrim(display_name);
  previous ecosort_private.player_identity;
begin
  if clean is null or char_length(clean) not between 2 and 24
      or clean ~ '[[:cntrl:]<>]' or avatar_id is null then
    raise exception 'Invalid explorer identity' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(actor::text, 1818012));
  select * into previous from ecosort_private.player_identity where player_id = actor;
  if previous.display_name = clean and previous.avatar_id = avatar_id then
    return public.ecosort_player_identity(actor);
  end if;
  if coalesce(previous.revision, 0) is distinct from expected_revision then
    raise exception 'Profile changed. Refresh before saving.' using errcode = '40001';
  end if;
  if avatar_id not in ('mika','kai','amara','mateo','lin') and not exists (
    select 1 from ecosort_private.eco_catalog c
    join ecosort_private.eco_ownership o on o.item_id = c.id
    where c.id = avatar_id and c.category = 'playerAvatar' and o.player_id = actor
  ) then
    raise exception 'Avatar is unavailable for this player' using errcode = '22023';
  end if;
  insert into ecosort_private.player_identity as current_identity (player_id, display_name, avatar_id)
    values (actor, clean, ecosort_player_identity_save.avatar_id)
    on conflict (player_id) do update set display_name = excluded.display_name,
      avatar_id = excluded.avatar_id, revision = current_identity.revision + 1, updated_at = clock_timestamp();
  return public.ecosort_player_identity(actor);
end;
$$;

create function public.ecosort_players_admin_full_profile(player_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  subject_id uuid := player_id;
  profile jsonb;
  user_summary jsonb;
  extras jsonb;
  today date := ecosort_private.reward_day(now());
begin
  perform ecosort_private.require_player_admin();
  profile := public.ecosort_players_admin_profile(subject_id);
  select jsonb_build_object(
    'ecoCoins', coalesce((select w.balance from ecosort_private.eco_wallet w where w.player_id = subject_id), 0),
    'walletEarned', coalesce(sum(l.amount) filter (where l.amount > 0), 0),
    'walletSpent', -coalesce(sum(l.amount) filter (where l.kind = 'purchase'), 0)
  ) into user_summary from ecosort_private.eco_ledger l where l.player_id = subject_id;
  user_summary := user_summary || coalesce((
    select jsonb_build_object('displayName', i.display_name, 'avatarId', i.avatar_id)
    from ecosort_private.player_identity i where i.player_id = subject_id
  ), '{}'::jsonb);
  select jsonb_build_object(
    'wallet', coalesce((
      select jsonb_agg(jsonb_build_object('title', row.description, 'fields', jsonb_build_object(
        'Type', row.kind, 'EcoCoins', row.amount, 'Balance after', row.after_balance,
        'Source', row.source, 'Recorded at', row.recorded_at
      )) order by row.id desc)
      from (select * from ecosort_private.eco_ledger l where l.player_id = subject_id order by l.id desc limit 100) row
    ), '[]'::jsonb),
    'collection', coalesce((
      select jsonb_agg(jsonb_build_object('title', c.name, 'fields', jsonb_build_object(
        'Cosmetic ID', o.item_id, 'Category', c.category, 'Source', o.source, 'Acquired at', o.acquired_at
      )) order by o.acquired_at desc, o.item_id)
      from ecosort_private.eco_ownership o join ecosort_private.eco_catalog c on c.id = o.item_id
      where o.player_id = subject_id
    ), '[]'::jsonb),
    'equipment', coalesce((
      select jsonb_agg(jsonb_build_object('title', c.name, 'fields', jsonb_build_object(
        'Cosmetic ID', e.item_id, 'Slot', e.category
      )) order by e.category)
      from ecosort_private.eco_equipment e join ecosort_private.eco_catalog c on c.id = e.item_id
      where e.player_id = subject_id
    ), '[]'::jsonb),
    'achievements', coalesce((
      select jsonb_agg(jsonb_build_object(
        'title', coalesce(u.definition->>'title', d.title),
        'fields', jsonb_build_object(
          'Achievement ID', d.id,
          'Progress', case when u.honor_id is not null then (u.definition->>'target')::integer
            else least(d.target, ecosort_private.honor_value(m.metrics,d.rule,d.parameter)) end,
          'Target', coalesce((u.definition->>'target')::integer, d.target),
          'Status', case when claim.claim_key is not null then 'Claimed'
            when u.honor_id is not null then 'Unlocked' else 'Locked' end,
          'Featured', coalesce(f.honor_id = d.id, false),
          'Unlocked at', u.unlocked_at, 'Claimed at', claim.claimed_at
        )
      ) order by u.unlocked_at desc nulls last, d.id)
      from ecosort_private.honor_definitions d
      cross join (select ecosort_private.honor_metrics(subject_id) metrics offset 0) m
      left join ecosort_private.honor_unlocks u on u.player_id = subject_id and u.honor_id = d.id
      left join ecosort_private.honor_featured f on f.player_id = subject_id
      left join ecosort_private.progress_reward_claims claim
        on claim.player_id = subject_id and claim.claim_key = 'honor:' || d.id
      where d.status = 'published' or u.honor_id is not null
    ), '[]'::jsonb),
    'dailyChallenges', coalesce((
      select jsonb_agg(jsonb_build_object('title', r.title, 'fields', r.fields)
        order by r.day desc, r.position, r.title)
      from (
        select dates.day, 0 position, task.value->>'title' title, jsonb_build_object(
          'Date (Manila)', dates.day,
          'Mode', task.value->>'mode', 'Progress', task.value->'current', 'Target', task.value->'target',
          'Status', task.value->>'state', 'Reward EcoCoins', task.value->'coins'
        ) fields
        from (
          select today as day union select c.day from ecosort_private.daily_contributions c
          where c.player_id = subject_id and c.day between today - 14 and today
        ) dates
        cross join lateral jsonb_array_elements(
          ecosort_private.daily_board(subject_id, dates.day, now())->'tasks'
        ) task
        union all
        select ecosort_private.reward_day(c.claimed_at), 1, 'Reward claimed', jsonb_build_object(
          'Challenge', c.source, 'Type', c.kind, 'EcoCoins', c.amount, 'Claimed at', c.claimed_at
        )
        from ecosort_private.progress_reward_claims c where c.player_id = subject_id
          and c.kind in ('daily','bonus') and c.claimed_at >= now() - interval '15 days'
      ) r
    ), '[]'::jsonb)
  ) into extras;
  return jsonb_build_object(
    'player', (profile->'player') || user_summary,
    'sections', (profile->'sections') || extras
  );
end;
$$;

create or replace function public.ecosort_players_admin_roster()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object('players', coalesce((
    select jsonb_agg(ecosort_private.campaign_player_record(r.id, r.player) ||
      jsonb_build_object('displayName', i.display_name, 'avatarId', i.avatar_id,
        'ecoCoins', coalesce(w.balance, 0)) order by r.id)
    from ecosort_private.player_roster r
    left join ecosort_private.player_identity i on i.player_id = r.id
    left join ecosort_private.eco_wallet w on w.player_id = r.id
  ), '[]'::jsonb), 'canExport', true);
end;
$$;

revoke all on function public.ecosort_players_admin_full_profile(uuid), public.ecosort_player_identity(uuid),
  public.ecosort_player_identity_save(uuid,integer,text,text) from public, anon, authenticated;
grant execute on function public.ecosort_players_admin_full_profile(uuid), public.ecosort_player_identity(uuid),
  public.ecosort_player_identity_save(uuid,integer,text,text) to authenticated;

commit;
