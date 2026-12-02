begin;

create function public.ecosort_player_onboarding_skipped()
returns void language plpgsql security definer set search_path = '' as $$
declare
  player uuid := auth.uid();
begin
  if not ecosort_private.active_player_session(player)
    or not exists (select 1 from ecosort_private.analytics_players where id = player)
  then
    raise exception 'Active player session required' using errcode = '42501';
  end if;

  insert into ecosort_private.operations_audit(actor, action, entity, session_fingerprint)
  values (player, 'player.onboarding_skipped', 'Android guide',
    'player:onboarding_skipped:v1:' || player::text)
  on conflict (session_fingerprint) do nothing;
end;
$$;

revoke all on function public.ecosort_player_onboarding_skipped() from public, anon;
grant execute on function public.ecosort_player_onboarding_skipped() to authenticated;

commit;
