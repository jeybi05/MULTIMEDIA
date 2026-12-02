begin;

create or replace function public.ecosort_player_identity(expected_player uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  account_id uuid := ecosort_private.require_eco_player(expected_player);
begin
  return (
    select jsonb_build_object(
      'displayName', i.display_name,
      'avatarId', i.avatar_id,
      'revision', coalesce(i.revision, 0),
      'username', case when u.raw_user_meta_data->>'username' ~ '^[A-Za-z0-9_]{3,32}$'
        then u.raw_user_meta_data->>'username' end,
      'guideFinished', i.player_id is not null and (
        exists (
          select 1 from ecosort_private.operations_audit a
          where a.session_fingerprint in (
            'player:onboarding_skipped:v1:' || account_id::text,
            'player:onboarding_completed:v1:' || account_id::text
          )
        ) or exists (
          select 1 from ecosort_private.campaign_progress p where p.player_id = account_id
        )
      )
    )
    from auth.users u left join ecosort_private.player_identity i on i.player_id = u.id
    where u.id = account_id
  );
end;
$$;

create function public.ecosort_player_onboarding_completed()
returns void language plpgsql security definer set search_path = '' as $$
declare
  player uuid := ecosort_private.require_eco_player(auth.uid());
begin
  if not exists (select 1 from ecosort_private.player_identity where player_id = player) then
    raise exception 'Player profile required' using errcode = '42501';
  end if;

  insert into ecosort_private.operations_audit(actor, action, entity, session_fingerprint)
  values (player, 'player.onboarding_completed', 'Android guide',
    'player:onboarding_completed:v1:' || player::text)
  on conflict (session_fingerprint) do nothing;
end;
$$;

revoke all on function public.ecosort_player_onboarding_completed() from public, anon;
grant execute on function public.ecosort_player_onboarding_completed() to authenticated;

commit;
