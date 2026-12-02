-- Catcher can release its first three spawn slots at the start of the round.
-- After that opening wave, the original cumulative spawn limit still applies.
do $migration$
declare
  submit_definition text := pg_get_functiondef(
    'ecosort_private.ecosort_campaign_submit(uuid,jsonb)'::regprocedure
  );
  prior_limit constant text :=
    'event_count > duration / (rules->>''spawnInterval'')::integer + 1';
  opening_limit constant text :=
    'event_count > greatest(3, duration / (rules->>''spawnInterval'')::integer + 1)';
begin
  if strpos(submit_definition, opening_limit) > 0 then
    return;
  end if;
  if strpos(submit_definition, prior_limit) = 0
      or strpos(split_part(submit_definition, prior_limit, 2), 'Invalid session evidence count') = 0
      or split_part(submit_definition, prior_limit, 3) <> '' then
    raise exception 'Catcher submit evidence limit differs from the expected definition';
  end if;
  execute replace(submit_definition, prior_limit, opening_limit);
end;
$migration$;
