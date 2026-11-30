begin;

create table ecosort_private.eco_catalog (
  id text primary key,
  category text not null,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  description text not null default '' check (char_length(description) <= 1500),
  art text check (art is null or (char_length(art) <= 512 and art ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$')),
  price integer check (price between 1 and 100000),
  available boolean not null default true,
  status text not null default 'published' check (status in ('draft','published','retired')),
  included boolean not null default false,
  min_level integer not null default 1 check (min_level between 1 and 100),
  reward_level integer,
  revision integer not null default 1,
  check (not included or (price is null and available and status = 'published' and min_level = 1))
);

insert into ecosort_private.eco_catalog (id,category,name,price,included,reward_level) values
('bins-classic','catcherBinSkin','Classic Trash Bins',null,true,null),
('bins-nature','catcherBinSkin','Nature Collection',500,false,null),
('bins-tech','catcherBinSkin','Smart Tech Collection',1500,false,null),
('bins-gold','catcherBinSkin','Golden Collection',3000,false,null),
('arena-classic','catcherBackground','Tropical Outpost',null,true,null),
('arena-rainforest','catcherBackground','Rainforest Sanctuary',800,false,null),
('arena-future','catcherBackground','Future Eco City',1500,false,null),
('arena-midnight','catcherBackground','Midnight Expedition',2000,false,null),
('arena-ocean','catcherBackground','Ocean Research Station',2500,false,null),
('maze-classic','mazeTheme','Classic Garden Maze',null,true,null),
('maze-ancient','mazeTheme','Ancient Forest Maze',1000,false,null),
('maze-lab','mazeTheme','Eco Laboratory Maze',1800,false,null),
('maze-ocean','mazeTheme','Ocean Sanctuary Maze',2500,false,null),
('maze-emerald','mazeTheme','Emerald Nature Reserve',3000,false,null),
('mascot-classic','mascotOutfit','Classic Explorer',null,true,null),
('mascot-ocean','mascotOutfit','Ocean Explorer',1500,false,null),
('mascot-rainforest','mascotOutfit','Rainforest Guardian',2000,false,null),
('mascot-coastal','mascotOutfit','Coastal Researcher',2500,false,null),
('mika','playerAvatar','Mika',null,true,null),
('kai','playerAvatar','Kai',null,true,null),
('amara','playerAvatar','Amara',null,true,null),
('mateo','playerAvatar','Mateo',null,true,null),
('lin','playerAvatar','Lin',null,true,null),
('avatar-ranger','playerAvatar','Botanical Ranger Portrait',900,false,null),
('avatar-ecologist','playerAvatar','Master Ecologist Portrait',null,false,null),
('border-classic','avatarBorder','Classic Explorer',null,true,null),
('border-emerald','avatarBorder','Emerald',300,false,null),
('border-sapphire','avatarBorder','Sapphire',500,false,null),
('border-amethyst','avatarBorder','Amethyst',800,false,null),
('border-golden','avatarBorder','Golden',1500,false,null),
('border-legendary','avatarBorder','Legendary',3000,false,null),
('banner-tropical','profileBanner','Tropical Expedition',null,true,null),
('banner-rainforest','profileBanner','Rainforest Sanctuary',550,false,null),
('banner-ocean','profileBanner','Ocean Guardian',750,false,null),
('banner-lab','profileBanner','Environmental Laboratory',1100,false,null),
('title-none','playerTitle','No cosmetic title',null,true,null),
('title-forest','playerTitle','Forest Defender',300,false,null),
('title-ocean','playerTitle','Ocean Protector',650,false,null),
('title-sorter','playerTitle','Sorting Specialist',null,false,null),
('title-pathfinder','playerTitle','Maze Pathfinder',null,false,null),
('title-scholar','playerTitle','Eco Scholar',null,false,null),
('title-master','playerTitle','Master Recycler',null,false,null),
('border-explorer','avatarBorder','Explorer Profile Border',null,false,2),
('avatar-diver','playerAvatar','Coastal Diver Portrait',null,false,3),
('mascot-forest','mascotOutfit','Forest Ranger',null,false,5),
('mascot-ocean-guardian','mascotOutfit','Ocean Guardian',null,false,7),
('mascot-scientist','mascotOutfit','Eco Scientist',null,false,9),
('banner-expedition','profileBanner','Golden Expedition Banner',null,false,12),
('mascot-golden-protector','mascotOutfit','Golden Protector',null,false,15),
('border-aurora','avatarBorder','Aurora Profile Border',null,false,18),
('mascot-legend','mascotOutfit','Legendary Guardian',null,false,21);

create table ecosort_private.eco_wallet (
  player_id uuid primary key references auth.users(id) on delete cascade,
  balance bigint not null default 0 check (balance >= 0)
);
create table ecosort_private.eco_ledger (
  id bigint generated always as identity primary key,
  player_id uuid not null references auth.users(id) on delete cascade,
  entry_key text not null,
  kind text not null check (kind in ('firstClear','star','perfect','stage','replay','level','purchase','adjustment')),
  amount integer not null check (amount <> 0),
  before_balance bigint not null,
  after_balance bigint not null check (after_balance >= 0 and after_balance = before_balance + amount),
  source text not null,
  description text not null,
  related_id text not null,
  actor_id uuid,
  recorded_at timestamptz not null default clock_timestamp(),
  unique (player_id, entry_key)
);
create table ecosort_private.eco_ownership (
  player_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null references ecosort_private.eco_catalog(id),
  source text not null,
  acquired_at timestamptz not null default clock_timestamp(),
  actor_id uuid,
  evidence text,
  primary key (player_id,item_id)
);
create table ecosort_private.eco_equipment (
  player_id uuid not null references auth.users(id) on delete cascade,
  category text not null,
  item_id text not null references ecosort_private.eco_catalog(id),
  primary key (player_id,category)
);

alter table ecosort_private.eco_catalog enable row level security;
alter table ecosort_private.eco_wallet enable row level security;
alter table ecosort_private.eco_ledger enable row level security;
alter table ecosort_private.eco_ownership enable row level security;
alter table ecosort_private.eco_equipment enable row level security;
revoke all on ecosort_private.eco_catalog, ecosort_private.eco_wallet, ecosort_private.eco_ledger,
  ecosort_private.eco_ownership, ecosort_private.eco_equipment from public, anon, authenticated;

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('eco-shop-art','eco-shop-art',true,3145728,array['image/png','image/jpeg','image/webp']);
create policy "EcoSort administrators upload shop artwork" on storage.objects
for insert to authenticated with check (
  bucket_id = 'eco-shop-art' and split_part(name,'/',1) = auth.uid()::text
  and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$'
  and (select public.ecosort_waste_can_upload())
);

create function ecosort_private.eco_lock(player uuid) returns bigint
language plpgsql set search_path = '' as $$
declare current_balance bigint;
begin
  insert into ecosort_private.eco_wallet(player_id) values (player) on conflict do nothing;
  select balance into strict current_balance from ecosort_private.eco_wallet
    where player_id = player for update;
  return current_balance;
end;
$$;

create function ecosort_private.eco_eligible(player uuid) returns boolean
language sql stable set search_path = '' as $$
  select exists (
    select 1 from auth.users u where u.id = player and u.is_anonymous is not true
      and u.email_confirmed_at is not null
      and not exists (select 1 from ecosort_private.admins a where a.user_id = u.id)
  );
$$;

create function ecosort_private.require_eco_player(expected_player uuid) returns uuid
language plpgsql stable set search_path = '' as $$
declare player uuid := ecosort_private.require_campaign_player(expected_player);
begin
  if not ecosort_private.eco_eligible(player) then
    raise exception 'Eligible player account required' using errcode = '42501';
  end if;
  return player;
end;
$$;

-- All balance mutations serialize on the wallet and write one ledger entry.
create function ecosort_private.eco_post(
  player uuid, key text, kind text, delta integer, source text,
  description text, related text, actor uuid default null
) returns boolean
language plpgsql set search_path = '' as $$
declare current_balance bigint := ecosort_private.eco_lock(player);
begin
  if exists(select 1 from ecosort_private.eco_ledger where player_id = player and entry_key = key) then
    return false;
  end if;
  if current_balance + delta < 0 then
    raise exception 'Insufficient EcoCoins' using errcode = '22023';
  end if;
  insert into ecosort_private.eco_ledger(player_id,entry_key,kind,amount,before_balance,after_balance,source,description,related_id,actor_id)
    values(player,key,kind,delta,current_balance,current_balance + delta,source,description,related,actor);
  update ecosort_private.eco_wallet set balance = current_balance + delta where player_id = player;
  return true;
end;
$$;

create function ecosort_private.eco_player_level(player uuid) returns integer
language sql stable set search_path = '' as $$
  select (coalesce(sum(xp),0) / 500 + 1)::integer
  from ecosort_private.campaign_sessions where player_id = player and completed
    and not (submission #> '{result,practice}' is not distinct from 'true'::jsonb
      or submission #> '{result,tutorial}' is not distinct from 'true'::jsonb);
$$;

create function ecosort_private.eco_reward_session(s ecosort_private.campaign_sessions)
returns void language plpgsql set search_path = '' as $$
declare
  stage text;
  star integer;
  player_level integer;
  reached integer;
begin
  if not s.completed or not ecosort_private.eco_eligible(s.player_id)
      or s.submission #> '{result,practice}' = 'true'::jsonb
      or s.submission #> '{result,tutorial}' = 'true'::jsonb then return; end if;
  perform ecosort_private.eco_lock(s.player_id);
  perform ecosort_private.eco_post(s.player_id,'clear:'||s.level_id,'firstClear',50,s.level_id,'First campaign clear',s.session_id);
  for star in 1..least(s.stars,3) loop
    perform ecosort_private.eco_post(s.player_id,'star:'||s.level_id||':'||star,'star',20,s.level_id,'Campaign star '||star,s.session_id);
  end loop;
  if s.correct > 0 and s.incorrect = 0 and s.unanswered = 0 then
    perform ecosort_private.eco_post(s.player_id,'perfect:'||s.level_id,'perfect',30,s.level_id,'First flawless mission',s.session_id);
  end if;
  select stage_id into strict stage from ecosort_private.campaign_levels where level_id = s.level_id;
  if not exists (
    select 1 from ecosort_private.campaign_levels l where l.stage_id = stage
      and not exists (select 1 from ecosort_private.campaign_sessions c
        where c.player_id = s.player_id and c.level_id = l.level_id and c.completed
          and not (c.submission #> '{result,practice}' is not distinct from 'true'::jsonb
            or c.submission #> '{result,tutorial}' is not distinct from 'true'::jsonb)
          and c.cursor_id <= s.cursor_id)
  ) then
    perform ecosort_private.eco_post(s.player_id,'stage:'||stage,'stage',250,stage,'Campaign stage completed',s.session_id);
  end if;
  -- Cap replays by server receipt date in Manila. Client timestamps cannot reset the cap.
  if exists(select 1 from ecosort_private.campaign_sessions c where c.player_id = s.player_id
      and c.level_id = s.level_id and c.completed and c.cursor_id < s.cursor_id
      and not (c.submission #> '{result,practice}' is not distinct from 'true'::jsonb
        or c.submission #> '{result,tutorial}' is not distinct from 'true'::jsonb))
     and (select count(*) from ecosort_private.eco_ledger e
       join ecosort_private.campaign_sessions c on c.player_id = e.player_id and c.session_id = e.related_id
       where e.player_id = s.player_id and e.kind = 'replay'
         and (c.received_at at time zone 'Asia/Manila')::date = (s.received_at at time zone 'Asia/Manila')::date) < 5 then
    perform ecosort_private.eco_post(s.player_id,'replay:'||s.session_id,'replay',10,s.level_id,'Successful campaign replay',s.session_id);
  end if;
  select (coalesce(sum(xp),0) / 500 + 1)::integer into player_level
    from ecosort_private.campaign_sessions where player_id = s.player_id and cursor_id <= s.cursor_id and completed
      and not (submission #> '{result,practice}' is not distinct from 'true'::jsonb
        or submission #> '{result,tutorial}' is not distinct from 'true'::jsonb);
  for reached in 2..player_level loop
    perform ecosort_private.eco_post(s.player_id,'level:'||reached,'level',100,'level:'||reached,'Campaign player level '||reached,s.session_id);
  end loop;
  insert into ecosort_private.eco_ownership(player_id,item_id,source,evidence)
    select s.player_id,id,'Verified campaign progression',s.session_id
    from ecosort_private.eco_catalog where reward_level <= player_level
    on conflict do nothing;
end;
$$;

create function ecosort_private.eco_after_campaign() returns trigger
language plpgsql set search_path = '' as $$
begin
  perform ecosort_private.eco_reward_session(new);
  return new;
end;
$$;
create trigger eco_campaign_reward after insert on ecosort_private.campaign_sessions
for each row execute function ecosort_private.eco_after_campaign();

-- Restore eligible historical rewards from server-accepted receipts only.
do $$
declare session_record ecosort_private.campaign_sessions%rowtype;
begin
  for session_record in select * from ecosort_private.campaign_sessions where completed order by cursor_id loop
    perform ecosort_private.eco_reward_session(session_record);
  end loop;
end;
$$;

create function public.ecosort_eco_state(expected_player uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare player uuid := ecosort_private.require_eco_player(expected_player);
begin
  return jsonb_build_object(
    'version',1,'playerId',player,'historical',true,
    'balance',coalesce((select balance from ecosort_private.eco_wallet where player_id = player),0),
    'level',ecosort_private.eco_player_level(player),
    'ledger',coalesce((select jsonb_agg(jsonb_build_object(
      'key',entry_key,'playerId',player,'type',kind,'amount',amount,'before',before_balance,
      'after',after_balance,'source',source,'at',recorded_at,'description',description
    ) order by id) from ecosort_private.eco_ledger where player_id = player),'[]'::jsonb),
    'owned',coalesce((select jsonb_object_agg(item_id,jsonb_build_object(
      'source',source,'at',acquired_at
    )) from ecosort_private.eco_ownership where player_id = player),'{}'::jsonb),
    'equipped',coalesce((select jsonb_object_agg(category,item_id)
      from ecosort_private.eco_equipment where player_id = player),'{}'::jsonb),
    'catalog',coalesce((select jsonb_agg(to_jsonb(c) order by c.id)
      from ecosort_private.eco_catalog c where (status = 'published' and available)
      or exists(select 1 from ecosort_private.eco_ownership o where o.player_id = player and o.item_id = c.id)),'[]'::jsonb)
  );
end;
$$;

create function public.ecosort_eco_buy(expected_player uuid, cosmetic_id text, expected_price integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  player uuid := ecosort_private.require_eco_player(expected_player);
  current_balance bigint := ecosort_private.eco_lock(player);
  offer ecosort_private.eco_catalog%rowtype;
begin
  select * into offer from ecosort_private.eco_catalog where id = cosmetic_id for share;
  if not found then return jsonb_build_object('status','unavailable'); end if;
  if offer.included or exists(select 1 from ecosort_private.eco_ownership where player_id = player and item_id = cosmetic_id) then
    return jsonb_build_object('status','alreadyOwned','balance',current_balance);
  end if;
  if offer.status <> 'published' or not offer.available or offer.price is null
      or ecosort_private.eco_player_level(player) < offer.min_level then
    return jsonb_build_object('status','unavailable');
  end if;
  if offer.price is distinct from expected_price then return jsonb_build_object('status','priceChanged'); end if;
  if current_balance < offer.price then return jsonb_build_object('status','insufficient','balance',current_balance); end if;
  perform ecosort_private.eco_post(player,'purchase:'||cosmetic_id,'purchase',-offer.price,cosmetic_id,offer.name,cosmetic_id);
  insert into ecosort_private.eco_ownership(player_id,item_id,source)
    values(player,cosmetic_id,'Eco Shop');
  return jsonb_build_object('status','success','balance',current_balance - offer.price);
end;
$$;

create function public.ecosort_eco_equip(expected_player uuid, equipment_slot text, cosmetic_id text)
returns text language plpgsql security definer set search_path = '' as $$
declare
  player uuid := ecosort_private.require_eco_player(expected_player);
  item ecosort_private.eco_catalog%rowtype;
begin
  perform ecosort_private.eco_lock(player);
  if cosmetic_id is null then
    delete from ecosort_private.eco_equipment where player_id = player and category = equipment_slot;
  else
    select * into item from ecosort_private.eco_catalog where id = cosmetic_id;
    if not found or item.category is distinct from equipment_slot then return 'wrongSlot'; end if;
    if not item.included and not exists (
      select 1 from ecosort_private.eco_ownership where player_id = player and item_id = cosmetic_id
    ) then return 'notOwned'; end if;
    insert into ecosort_private.eco_equipment values(player,equipment_slot,cosmetic_id)
      on conflict (player_id,category) do update set item_id = excluded.item_id;
  end if;
  return 'success';
end;
$$;

create function public.ecosort_eco_admin_catalog() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return (select coalesce(jsonb_agg(to_jsonb(c) order by c.category,c.name,c.id),'[]'::jsonb)
    from ecosort_private.eco_catalog c);
end;
$$;

create function public.ecosort_eco_admin_offer(cosmetic_id text, expected_revision integer, offer jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer; artwork text := nullif(offer->>'art','');
begin
  perform ecosort_private.require_player_admin();
  if artwork is not null and not exists (
    select 1 from storage.objects where bucket_id = 'eco-shop-art' and name = artwork
  ) then raise exception 'Upload a supported shop image first' using errcode = '22023'; end if;
  -- A bundled renderer ID owns its category. Creating an offer activates that ID.
  update ecosort_private.eco_catalog
  set name = btrim(offer->>'name'), description = coalesce(offer->>'description',''),
    art = artwork, price = (offer->>'price')::integer,
    available = (offer->>'available')::boolean, status = offer->>'status',
    min_level = (offer->>'min_level')::integer,
    included = included or coalesce((offer->>'included')::boolean,false),
    revision = revision + 1
  where id = cosmetic_id and revision = expected_revision
    and (not included or offer->>'status' = 'published')
  returning revision into saved;
  if saved is null then raise exception 'Refresh the compatible cosmetic before saving' using errcode = '40001'; end if;
  return saved;
end;
$$;

create function public.ecosort_eco_admin_monitor() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'issued',coalesce((select sum(amount) from ecosort_private.eco_ledger where amount > 0),0),
    'spent',coalesce((select -sum(amount) from ecosort_private.eco_ledger where kind = 'purchase'),0),
    'wallets',coalesce((select jsonb_agg(to_jsonb(w) order by w.balance desc,w.player_id)
      from (select u.id as player_id, coalesce(wallet.balance,0) as balance,
        coalesce(nullif(u.raw_user_meta_data->>'full_name',''),nullif(u.raw_user_meta_data->>'username','')) as name
        from auth.users u left join ecosort_private.eco_wallet wallet on wallet.player_id = u.id
        where ecosort_private.eco_eligible(u.id)
        order by balance desc,player_id limit 200) w),'[]'::jsonb),
    'transactions',coalesce((select jsonb_agg(to_jsonb(t) order by t.id desc)
      from (select * from ecosort_private.eco_ledger order by id desc limit 200) t),'[]'::jsonb),
    'collections',coalesce((select jsonb_agg(to_jsonb(o) order by o.acquired_at desc,o.player_id,o.item_id)
      from (select * from ecosort_private.eco_ownership order by acquired_at desc,player_id,item_id limit 200) o),'[]'::jsonb),
    'equipment',coalesce((select jsonb_agg(to_jsonb(e) order by e.player_id,e.category)
      from (select * from ecosort_private.eco_equipment order by player_id,category limit 200) e),'[]'::jsonb)
  );
end;
$$;

create function public.ecosort_eco_admin_adjust(target_player uuid, operation_id uuid, delta integer, reason text)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  if not ecosort_private.eco_eligible(target_player) or operation_id is null or delta is null or delta = 0
      or abs(delta::bigint) > 100000 or coalesce(char_length(btrim(reason)),0) not between 1 and 1000 then
    raise exception 'Adjustment requires an amount and documented reason' using errcode = '22023';
  end if;
  return ecosort_private.eco_post(target_player,'adjustment:'||operation_id,'adjustment',delta,
    'Administrator adjustment',btrim(reason),operation_id::text,auth.uid());
end;
$$;

create function public.ecosort_eco_admin_restore(target_player uuid, cosmetic_id text, evidence_reference text)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  if not ecosort_private.eco_eligible(target_player)
      or coalesce(char_length(btrim(evidence_reference)),0) not between 1 and 1000 then
    raise exception 'Verified ownership evidence is required' using errcode = '22023';
  end if;
  perform ecosort_private.eco_lock(target_player);
  insert into ecosort_private.eco_ownership(player_id,item_id,source,actor_id,evidence)
    values(target_player,cosmetic_id,'Verified ownership restoration',auth.uid(),btrim(evidence_reference))
    on conflict do nothing;
  return found;
end;
$$;

revoke all on function public.ecosort_eco_state(uuid), public.ecosort_eco_buy(uuid,text,integer),
  public.ecosort_eco_equip(uuid,text,text), public.ecosort_eco_admin_catalog(),
  public.ecosort_eco_admin_offer(text,integer,jsonb), public.ecosort_eco_admin_monitor(),
  public.ecosort_eco_admin_adjust(uuid,uuid,integer,text), public.ecosort_eco_admin_restore(uuid,text,text)
from public, anon, authenticated;
grant execute on function public.ecosort_eco_state(uuid), public.ecosort_eco_buy(uuid,text,integer),
  public.ecosort_eco_equip(uuid,text,text), public.ecosort_eco_admin_catalog(),
  public.ecosort_eco_admin_offer(text,integer,jsonb), public.ecosort_eco_admin_monitor(),
  public.ecosort_eco_admin_adjust(uuid,uuid,integer,text), public.ecosort_eco_admin_restore(uuid,text,text)
to authenticated;

commit;
