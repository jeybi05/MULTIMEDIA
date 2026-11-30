begin;

create table ecosort_private.waste_items (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9_-]{0,63}$'),
  revision integer not null check (revision > 0),
  draft jsonb not null,
  published jsonb,
  assigned_levels text[] not null default '{}',
  bundled_image text,
  check (jsonb_typeof(draft) = 'object'),
  check (published is null or jsonb_typeof(published) = 'object')
);
create table ecosort_private.waste_catalog_releases (
  version integer generated always as identity primary key,
  snapshot jsonb not null,
  published_at timestamptz not null default now(),
  published_by uuid
);
alter table ecosort_private.waste_items enable row level security;
alter table ecosort_private.waste_catalog_releases enable row level security;
revoke all on ecosort_private.waste_items, ecosort_private.waste_catalog_releases from public, anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('waste-catalog-images', 'waste-catalog-images', true, 3145728,
  array['image/png', 'image/jpeg', 'image/webp']);

create function public.ecosort_waste_can_upload()
returns boolean language sql stable security definer set search_path = '' as $$
  select ecosort_private.active_player_session(auth.uid()) and exists (
    select 1 from ecosort_private.admins a where a.user_id = auth.uid()
  );
$$;
revoke all on function public.ecosort_waste_can_upload() from public, anon, authenticated;
grant execute on function public.ecosort_waste_can_upload() to authenticated;

create policy "EcoSort administrators upload catalog images"
on storage.objects for insert to authenticated with check (
  bucket_id = 'waste-catalog-images'
  and split_part(name, '/', 1) = auth.uid()::text
  and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$'
  and (select public.ecosort_waste_can_upload())
);

insert into ecosort_private.waste_items (id, revision, draft, published, assigned_levels, bundled_image)
select item->>'id', 1, draft.record, draft.record, enrolled.levels, item->>'image'
from (values
  ('{"id":"banana","name":"Banana peel","category":"biodegradable","material":"organic","description":"Banana peels can break down with other compostable food scraps.","image":"assets/expedition/games/waste/banana.webp","notes":"Soft fruit peel with no plastic sticker or wrapper.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"bottle","name":"Clean plastic beverage bottle","category":"recyclable","material":"plastic","description":"This rigid beverage bottle can be recovered when the local program accepts its plastic type and it is empty and clean.","image":"assets/expedition/games/waste/bottle.webp","notes":"Clear or tinted rigid drink bottle; empty liquids before sorting.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"plastic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"tissue","name":"Used tissue","category":"residual","material":"paper","description":"Used tissues contain moisture and other residues that can contaminate clean paper recycling. This depot collects them with residual waste.","image":"assets/expedition/games/waste/tissue.webp","notes":"Soft soiled paper hygiene item — cannot enter clean paper recycling.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"battery","name":"Used battery","category":"special","material":"other","description":"Batteries can short-circuit in mixed waste, and some can start fires. This depot collects them separately by battery type.","image":"assets/expedition/games/waste/battery.webp","notes":"Cylindrical or button cell power source.\nAvoid crushing or puncturing batteries. If a battery is damaged, ask the manufacturer or local waste service how to handle it.","guidance":"Check the battery type and use a designated local service that accepts it.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"apple","name":"Apple core","category":"biodegradable","material":"organic","description":"Compost apple cores with other food scraps.","image":"assets/expedition/games/waste/apple.webp","notes":"Look for the seed pocket and stem left after eating the fruit.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"orange","name":"Orange peel","category":"biodegradable","material":"organic","description":"Citrus peel is organic and breaks down during composting.","image":"assets/expedition/games/waste/orange.webp","notes":"The thick, dimpled citrus skin is an organic fruit scrap.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"vegetables","name":"Vegetable scraps","category":"biodegradable","material":"organic","description":"Vegetable trimmings can go into compost collection.","image":"assets/expedition/games/waste/vegetables.webp","notes":"Look for leaves, stems, and peelings separated from packaging.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"leaf","name":"Dry leaf","category":"biodegradable","material":"organic","description":"Dry leaves supply carbon in a compost mix.","image":"assets/expedition/games/waste/leaf.webp","notes":"A dry, crisp leaf has visible veins and no plastic coating.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"grass","name":"Grass clippings","category":"biodegradable","material":"organic","description":"Small amounts of untreated grass clippings can be composted.","image":"assets/expedition/games/waste/grass.webp","notes":"The thin, cut blades identify untreated lawn trimmings.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"eggshell","name":"Eggshells","category":"biodegradable","material":"organic","description":"Crushed eggshells can be included in many food-scrap compost systems.","image":"assets/expedition/games/waste/eggshell.webp","notes":"Hard, brittle shell fragments may have a thin membrane inside.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"rind","name":"Watermelon rind","category":"biodegradable","material":"organic","description":"Chop fruit rinds for easier composting.","image":"assets/expedition/games/waste/rind.webp","notes":"The firm green shell and pale underside are parts of the fruit.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"tea","name":"Loose used tea leaves","category":"biodegradable","material":"organic","description":"Compost the leaves separately from any plastic-lined bag.","image":"assets/expedition/games/waste/tea.webp","notes":"Look for loose wet leaves separated from the bag, staple, and tag.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":3,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"branch","name":"Small plant cutting","category":"biodegradable","material":"organic","description":"Use the accepted green-waste stream for untreated plant trimmings.","image":"assets/expedition/games/waste/branch.webp","notes":"A woody stem with cut ends or leaves is a plant trimming.","guidance":"Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.","difficulty":3,"catcher":true,"maze":true,"mazeBin":"organic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"aluminum","name":"Clean aluminum can","category":"recyclable","material":"metal","description":"Empty, rinse and send the can to accepted metal recycling.","image":"assets/expedition/games/waste/aluminum.webp","notes":"A lightweight drink can usually has a pull tab and a thin metal wall.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"metal","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"cardboard","name":"Clean cardboard box","category":"recyclable","material":"paper","description":"Keep clean cardboard dry and flatten it for collection.","image":"assets/expedition/games/waste/cardboard.webp","notes":"Corrugated cardboard often shows a wavy middle layer along its edge.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"paper","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"newspaper","name":"Clean newspaper","category":"recyclable","material":"paper","description":"Clean, dry newspaper can enter paper recycling.","image":"assets/expedition/games/waste/newspaper.webp","notes":"Look for dry printed newsprint without greasy stains.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"paper","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"office-paper","name":"Clean office paper","category":"recyclable","material":"paper","description":"Keep clean paper separate from food and liquids.","image":"assets/expedition/games/waste/office-paper.webp","notes":"Look for dry sheets without food stains or plastic lamination.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":1,"catcher":true,"maze":true,"mazeBin":"paper","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"glass-bottle","name":"Clean glass beverage bottle","category":"recyclable","material":"glass","description":"Separate clean bottles where the local glass program accepts them.","image":"assets/expedition/games/waste/glass-bottle.webp","notes":"A rigid, heavy, transparent bottle and narrow neck are useful clues.\nHandle carefully; keep intact and do not mix broken shards with loose paper.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"glass","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"jar","name":"Clean glass jar","category":"recyclable","material":"glass","description":"Empty and rinse the jar. Follow local lid guidance.","image":"assets/expedition/games/waste/jar.webp","notes":"Look for thick glass, a wide mouth, and a removable lid.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"glass","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"steel","name":"Clean steel food can","category":"recyclable","material":"metal","description":"Empty the can for accepted metal collection. Avoid sharp edges.","image":"assets/expedition/games/waste/steel.webp","notes":"A food can often has a rigid ribbed wall and a removable or pull-tab lid.\nWatch for sharp lid edges when rinsing and sorting.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":2,"catcher":true,"maze":true,"mazeBin":"metal","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"rigid-tub","name":"Accepted clean rigid tub","category":"recyclable","material":"plastic","description":"This clean rigid container is accepted by the depot recycling program.","image":"assets/expedition/games/waste/rigid-tub.webp","notes":"The tub holds its shape. Confirm that the material is accepted locally.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":3,"catcher":true,"maze":true,"mazeBin":"plastic","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"paper-bag","name":"Clean kraft paper bag","category":"recyclable","material":"paper","description":"A clean uncoated paper bag can join the paper stream.","image":"assets/expedition/games/waste/paper-bag.webp","notes":"Check that the bag is dry and has no wax or plastic lining.","guidance":"Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.","difficulty":3,"catcher":true,"maze":true,"mazeBin":"paper","guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"diaper","name":"Used disposable diaper","category":"residual","material":"other","description":"Used diapers contain absorbent layers and bodily waste, which make them unsuitable for this depot’s recycling or compost streams.","image":"assets/expedition/games/waste/diaper.webp","notes":"Look for a padded absorbent core and fastening tabs.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"wrapper","name":"Non-recyclable snack wrapper","category":"residual","material":"other","description":"Mixed thin layers cannot be separated by the depot recycling stream.","image":"assets/expedition/games/waste/wrapper.webp","notes":"A crinkly snack wrapper may have a glossy outer layer and shiny lining.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"dirty-pouch","name":"Greasy plastic pouch","category":"residual","material":"plastic","description":"The food-soiled film is unsuitable for the depot recycling stream.","image":"assets/expedition/games/waste/dirty-pouch.webp","notes":"Look for streaks of grease or food on the flexible plastic.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"pad","name":"Used sanitary pad","category":"residual","material":"other","description":"Used sanitary pads contain absorbent layers and bodily waste. This depot collects them with residual waste.","image":"assets/expedition/games/waste/pad.webp","notes":"Look for a soft absorbent core with a backing or adhesive strip.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"sachet","name":"Laminated sachet","category":"residual","material":"other","description":"The depot cannot separate the bonded layers in this sachet.","image":"assets/expedition/games/waste/sachet.webp","notes":"Small tear-open packets often have multiple fused layers.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"mask","name":"Used household face mask","category":"residual","material":"other","description":"A used disposable mask combines filter fabric, elastic, and sometimes a nose strip that this depot cannot recycle together.","image":"assets/expedition/games/waste/mask.webp","notes":"Pleated filter fabric and elastic ear loops identify this disposable mask.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"foil-pouch","name":"Non-recyclable multilayer pouch","category":"residual","material":"other","description":"An apparent foil surface does not make bonded packaging metal recycling.","image":"assets/expedition/games/waste/foil-pouch.webp","notes":"Look for sealed edges and a flexible, shiny lining bonded to plastic.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"cup","name":"Greasy lined paper cup","category":"residual","material":"other","description":"Food residue and the lining make this cup unsuitable for the depot paper stream.","image":"assets/expedition/games/waste/cup.webp","notes":"A slick inner coating and oily stains distinguish this cup from clean paper.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":3,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"foam","name":"Food-soiled foam tray","category":"residual","material":"plastic","description":"This dirty foam tray is outside the accepted depot recycling stream.","image":"assets/expedition/games/waste/foam.webp","notes":"Look for a light, rigid tray with a foam texture and food residue.","guidance":"Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.","difficulty":3,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"phone","name":"Discarded mobile phone","category":"special","material":"other","description":"Phones contain electronic parts and a battery that need a separate electronics collection stream.","image":"assets/expedition/games/waste/phone.webp","notes":"A display, charging port, and battery enclosure are electronics clues.","guidance":"Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"tube","name":"Used fluorescent tube","category":"special","material":"other","description":"Keep intact and take it to designated lamp collection.","image":"assets/expedition/games/waste/tube.webp","notes":"The long glass tube has electrical pins at its ends.\nDo not break; fluorescent lamps contain trace mercury vapor.","guidance":"Ask your local lamp collection service whether it accepts fluorescent tubes.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"cable","name":"Discarded charger cable","category":"special","material":"other","description":"A charger cable contains metal conductors inside plastic insulation. Electronics collection can recover the metal.","image":"assets/expedition/games/waste/cable.webp","notes":"A flexible insulated cord with a charging connector at one or both ends.","guidance":"Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"power-bank","name":"Damaged power bank","category":"special","material":"other","description":"A power bank contains a rechargeable battery that can ignite if damaged. Use a collection service that accepts damaged devices.","image":"assets/expedition/games/waste/power-bank.webp","notes":"Look for charging ports and a battery casing. Bulging can indicate damage.\nAvoid charging, opening, or squeezing a damaged power bank. Contact the manufacturer or local hazardous waste service for handling instructions.","guidance":"Ask a local hazardous waste or electronics service that specifically accepts damaged rechargeable batteries.","difficulty":1,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"circuit","name":"Discarded circuit board","category":"special","material":"other","description":"Separate circuit boards for electronics recovery.","image":"assets/expedition/games/waste/circuit.webp","notes":"A rigid board with metallic traces and attached electronic parts.","guidance":"Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"charger","name":"Discarded wall charger","category":"special","material":"other","description":"Chargers belong in this depot’s electronics collection stream.","image":"assets/expedition/games/waste/charger.webp","notes":"Look for wall prongs and a charging port on a small power adapter.","guidance":"Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"bulb","name":"Used compact fluorescent lamp","category":"special","material":"other","description":"Keep fluorescent lamps intact for designated collection.","image":"assets/expedition/games/waste/bulb.webp","notes":"A compact fluorescent lamp often has a folded or coiled glass tube.\nStore in a protective box or sleeve so the glass coil stays intact.","guidance":"Use a local collection service that accepts fluorescent lamps.","difficulty":2,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"remote","name":"Broken electronic remote","category":"special","material":"other","description":"Use the electronics stream and handle any removable battery separately.","image":"assets/expedition/games/waste/remote.webp","notes":"Buttons plus a battery compartment identify a remote as electronics.","guidance":"Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.","difficulty":3,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb),
  ('{"id":"chemical","name":"Household chemical container with residue","category":"special","material":"other","description":"Follow its label and local household hazardous waste collection instructions.","image":"assets/expedition/games/waste/chemical.webp","notes":"Look for the original product label, hazard symbols, or residue.\nKeep the product in its original labeled container. Follow local hazardous waste guidance and avoid mixing chemicals or pouring them into drains.","guidance":"Follow the product label and contact your local household hazardous waste service for drop-off instructions.","difficulty":3,"catcher":true,"maze":false,"mazeBin":null,"guide":true,"status":"Published","revision":1}'::jsonb)
) as bundled(item)
cross join lateral (
  select array(
    select l.level_id from ecosort_private.campaign_levels l
    where l.mode in ('catcher','maze') and l.rules->'items' ? (item->>'id') order by l.level_id
  ) as levels
) enrolled
cross join lateral (select (item - 'revision') || jsonb_build_object('levelIds', enrolled.levels) as record) draft;

create function ecosort_private.waste_release_snapshot()
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'items', coalesce((
      select jsonb_object_agg(w.id, w.published)
      from ecosort_private.waste_items w where w.published is not null
    ), '{}'::jsonb),
    'levels', coalesce((
      select jsonb_object_agg(l.level_id, (
        select coalesce(jsonb_agg(w.id order by w.id), '[]'::jsonb)
        from ecosort_private.waste_items w
        where w.published is not null and l.level_id = any(w.assigned_levels)
      )) from ecosort_private.campaign_levels l where l.mode in ('catcher', 'maze')
    ), '{}'::jsonb)
  );
$$;

insert into ecosort_private.waste_catalog_releases (snapshot)
values (ecosort_private.waste_release_snapshot());

create function public.ecosort_waste_catalog()
returns jsonb language sql stable security definer set search_path = '' as $$
  select r.snapshot || jsonb_build_object('version', r.version, 'schema', 1)
  from ecosort_private.waste_catalog_releases r order by r.version desc limit 1;
$$;

create function public.ecosort_waste_admin_library()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'canEdit', true,
    'items', coalesce((
      select jsonb_object_agg(w.id, w.draft || jsonb_build_object(
        'revision', w.revision, 'publishedLevelIds', w.assigned_levels,
        'live', w.published is not null
      )) from ecosort_private.waste_items w
    ), '{}'::jsonb),
    'catalogVersion', (public.ecosort_waste_catalog())->'version',
    'publishedItems', (public.ecosort_waste_catalog())->'items',
    'levels', (public.ecosort_waste_catalog())->'levels'
  );
end;
$$;

create function public.ecosort_waste_admin_save(
  item_id text, expected_revision integer, item_record jsonb, operation text
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  previous ecosort_private.waste_items%rowtype;
  next_revision integer;
  next_record jsonb;
  levels text[];
  affected text[];
  category text := item_record->>'category';
  material text := item_record->>'material';
  image text := coalesce(item_record->>'image', '');
  catalog_version integer;
  field record;
begin
  perform ecosort_private.require_player_admin();
  if not coalesce(item_id ~ '^[a-z0-9][a-z0-9_-]{0,63}$', false)
      or jsonb_typeof(item_record) is distinct from 'object'
      or pg_column_size(item_record) > 16384
      or not coalesce(operation in ('draft', 'publish', 'archive', 'unpublish'), false)
      or item_record - array[
        'name', 'description', 'image', 'category', 'material', 'difficulty', 'guidance',
        'notes', 'reference', 'catcher', 'maze', 'mazeBin', 'guide', 'levelIds'
      ] <> '{}'::jsonb then
    raise exception 'Invalid waste item' using errcode = '22023';
  end if;

  -- Serialize releases and validate assignments against the committed catalog.
  perform pg_advisory_xact_lock(1818004);
  select w.* into previous from ecosort_private.waste_items w where w.id = item_id;
  if previous.revision is distinct from expected_revision then
    raise exception 'Refresh this item before saving again' using errcode = '40001';
  end if;

  if not coalesce(category in ('biodegradable', 'recyclable', 'residual', 'special'), false)
      or not coalesce(material in ('paper', 'organic', 'plastic', 'glass', 'metal', 'other'), false)
      or jsonb_typeof(item_record->'difficulty') is distinct from 'number'
      or not coalesce(item_record->>'difficulty' in ('1','2','3'), false)
      or not coalesce(char_length(btrim(item_record->>'name')) between 1 and 120, false)
      or jsonb_typeof(item_record->'catcher') is distinct from 'boolean'
      or jsonb_typeof(item_record->'maze') is distinct from 'boolean'
      or jsonb_typeof(item_record->'guide') is distinct from 'boolean'
      or jsonb_typeof(item_record->'levelIds') is distinct from 'array' then
    raise exception 'Name, classification, difficulty, and assignments are required' using errcode = '22023';
  end if;
  for field in select key, value from jsonb_each(item_record) loop
    if field.key in ('name','description','image','guidance','notes','reference') and
        (jsonb_typeof(field.value) <> 'string'
          or char_length(field.value #>> '{}') > 2000) then
      raise exception 'Invalid waste item text or image field' using errcode = '22023';
    end if;
  end loop;
  if image <> '' and image is distinct from previous.bundled_image
      and image !~ '^https://[a-zA-Z0-9.-]+(:[0-9]+)?/[^[:space:]]+$' then
    raise exception 'Use a bundled image or a public HTTPS image' using errcode = '22023';
  end if;

  levels := array(select distinct value from jsonb_array_elements_text(item_record->'levelIds') order by value);
  if cardinality(levels) > 40 or exists (
    select 1 from unnest(levels) id
    where not exists (select 1 from ecosort_private.campaign_levels l where l.level_id = id
      and l.mode in ('catcher', 'maze'))
  ) then
    raise exception 'Unknown campaign level assignment' using errcode = '22023';
  end if;
  next_record := item_record || jsonb_build_object(
    'id', item_id, 'levelIds', levels, 'status',
    case operation when 'publish' then 'Published' when 'archive' then 'Archived' else 'Draft' end
  );
  if operation = 'publish' then
    if coalesce(btrim(item_record->>'description'), '') = ''
        or coalesce(btrim(item_record->>'guidance'), '') = '' or image = '' then
      raise exception 'Published items require a description, disposal guidance, and image' using errcode = '22023';
    end if;
    if item_record->'maze' = 'true'::jsonb and (
        material = 'other' or item_record->>'mazeBin' is distinct from material
        or category <> case when material = 'organic' then 'biodegradable' else 'recyclable' end
    ) then
      raise exception 'Maze destination must match the material and classification' using errcode = '22023';
    end if;
    if exists (
      select 1 from ecosort_private.campaign_levels l where l.level_id = any(levels) and (
        (l.mode = 'catcher' and item_record->'catcher' <> 'true'::jsonb)
        or (l.mode = 'maze' and (item_record->'maze' <> 'true'::jsonb
          or not exists (
            select 1 from ecosort_private.campaign_items c
            where l.rules->'items' ? c.item_id and c.maze_bin = material
          )))
      )
    ) then
      raise exception 'An assigned level has an incompatible game mapping' using errcode = '22023';
    end if;
  end if;

  affected := coalesce(previous.assigned_levels, '{}') ||
    case when operation = 'publish' then levels else '{}'::text[] end;
  next_revision := coalesce(previous.revision, 0) + 1;
  insert into ecosort_private.waste_items as w (id, revision, draft, published, assigned_levels)
  values (item_id, next_revision, next_record,
    case when operation = 'publish' then next_record end,
    case when operation = 'publish' then levels else '{}'::text[] end)
  on conflict (id) do update set
    revision = excluded.revision, draft = excluded.draft,
    published = case when operation = 'draft' then w.published else excluded.published end,
    assigned_levels = case when operation = 'draft' then w.assigned_levels else excluded.assigned_levels end;

  if operation <> 'draft' then
    if exists (
      select 1 from ecosort_private.campaign_levels l where l.level_id = any(affected) and (
        not exists (
          select 1 from ecosort_private.waste_items w
          where w.published is not null and l.level_id = any(w.assigned_levels)
        ) or (
          l.mode = 'maze' and exists (
            select 1 from ecosort_private.campaign_items c
            where l.rules->'items' ? c.item_id and c.maze_bin is not null
              and not exists (
                select 1 from ecosort_private.waste_items w
                where w.published->>'mazeBin' = c.maze_bin
                  and l.level_id = any(w.assigned_levels)
              )
          )
        )
      )
    ) then
      raise exception 'This change would leave a campaign level without required items' using errcode = '22023';
    end if;
    insert into ecosort_private.waste_catalog_releases (snapshot, published_by)
    values (ecosort_private.waste_release_snapshot(), auth.uid())
    returning version into catalog_version;
  end if;
  return jsonb_build_object('revision', next_revision, 'catalogVersion', catalog_version);
end;
$$;

create or replace function public.ecosort_campaign_submit(expected_player uuid, submission jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  player uuid := ecosort_private.require_campaign_player(expected_player);
  session_key text := submission->>'id';
  payload jsonb := submission->'result';
  level ecosort_private.campaign_levels%rowtype;
  previous ecosort_private.campaign_sessions%rowtype;
  rules jsonb;
  published_catalog jsonb;
  catalog_version integer;
  pool jsonb;
  scoring jsonb;
  event jsonb;
  events jsonb;
  event_count integer;
  event_position integer := 0;
  event_ms integer;
  seen_ids text[] := '{}';
  event_key text;
  question jsonb;
  quiz_slot jsonb;
  response jsonb;
  expected text;
  selected text;
  outcome text;
  selected_outcome text;
  parts integer;
  correct_parts integer;
  wall_start timestamptz;
  wall_end timestamptz;
  duration integer;
  completed boolean;
  passed boolean;
  correct_count integer := 0;
  wrong_count integer := 0;
  missing_count integer := 0;
  accuracy_total integer;
  accuracy_percent numeric;
  lives integer;
  combo integer := 0;
  multiplier numeric;
  score integer := 0;
  score_before integer;
  stars integer := 0;
  threshold jsonb;
  star_index integer := 0;
  attempt integer;
  xp integer;
  response_receipt jsonb;
begin
  if jsonb_typeof(submission) is distinct from 'object'
      or pg_column_size(submission) > 262144
      or not coalesce(session_key ~ '^[a-zA-Z0-9-]{8,80}$', false)
      or jsonb_typeof(payload) is distinct from 'object'
      or jsonb_typeof(submission->'completed') is distinct from 'boolean' then
    raise exception 'Invalid campaign submission' using errcode = '22023';
  end if;

  -- A player lock serializes attempts, first-clear XP and the sync cursor.
  perform pg_advisory_xact_lock(hashtextextended(player::text, 1818));
  select s.* into previous from ecosort_private.campaign_sessions s
  where s.player_id = player and s.session_id = session_key;
  if found then
    if previous.submission <> submission then
      raise exception 'Session identifier already used' using errcode = '23505';
    end if;
    return previous.receipt;
  end if;

  select l.* into level from ecosort_private.campaign_levels l
  where l.level_id = submission->>'levelId'
    and l.mode = payload->>'gameModeId' and l.stage_id = payload->>'stageId';
  if not found then
    raise exception 'Unknown campaign level' using errcode = '22023';
  end if;
  if level.level_number > 1 and not exists (
    select 1 from ecosort_private.campaign_levels prerequisite
    join ecosort_private.campaign_progress progress on progress.level_id = prerequisite.level_id
    where prerequisite.mode = level.mode and prerequisite.level_number = level.level_number - 1
      and progress.player_id = player and progress.first_clear_at is not null
  ) then
    raise exception 'Campaign prerequisite incomplete' using errcode = '22023';
  end if;
  rules := level.rules;
  pool := rules->'items';
  if payload ? 'catalogVersion' then
    if level.mode = 'quiz' or jsonb_typeof(payload->'catalogVersion') is distinct from 'number' then
      raise exception 'Invalid game catalog version' using errcode = '22023';
    end if;
    catalog_version := (payload->>'catalogVersion')::integer;
    select r.snapshot into published_catalog
    from ecosort_private.waste_catalog_releases r where r.version = catalog_version;
    if not found then
      raise exception 'Unknown published game catalog' using errcode = '22023';
    end if;
    pool := published_catalog->'levels'->level.level_id;
  end if;
  scoring := rules->'scoring';
  completed := (submission->>'completed')::boolean;
  wall_start := (payload->>'startedAt')::timestamptz;
  wall_end := (submission->>'at')::timestamptz;
  duration := (payload->>'durationMs')::integer;
  if wall_start is null or wall_end is null or not isfinite(wall_start) or not isfinite(wall_end)
      or wall_start > wall_end or wall_end > now() + interval '10 minutes'
      or duration is null or duration < 0
      or duration > coalesce((rules->>'seconds')::integer * 1000 + 1000, 86400000)
      or duration > extract(epoch from wall_end - wall_start) * 1000 + 5000 then
    raise exception 'Invalid session timing' using errcode = '22023';
  end if;

  events := payload->case level.mode when 'catcher' then 'events'
    when 'maze' then 'deliveries' else 'outcomes' end;
  if jsonb_typeof(events) is distinct from 'array' then
    raise exception 'Session evidence is missing' using errcode = '22023';
  end if;
  event_count := jsonb_array_length(events);
  if event_count > 200
      or (level.mode = 'catcher' and event_count > duration / (rules->>'spawnInterval')::integer + 1)
      or (level.mode = 'quiz' and event_count <> jsonb_array_length(rules->'slots')) then
    raise exception 'Invalid session evidence count' using errcode = '22023';
  end if;
  lives := (rules->>'lives')::integer;
  for event in select value from jsonb_array_elements(events) loop
    event_ms := (event->>'elapsedMs')::integer;
    if event_ms is null or event_ms < 0 or event_ms > duration + 1000 then
      raise exception 'Invalid evidence timing' using errcode = '22023';
    end if;
    correct_parts := 0;
    parts := 0;
    score_before := score;
    if level.mode = 'quiz' then
      quiz_slot := rules->'slots'->event_position;
      event_key := event->>'questionId';
      select q.rules into question from ecosort_private.campaign_questions q
      where q.question_id = event_key and q.version = (event->>'version')::integer;
      if not found or event_key = any(seen_ids)
          or question->>'kind' <> quiz_slot->>'kind'
          or (quiz_slot->>'topic' is not null and question->>'topic' is distinct from quiz_slot->>'topic')
          or (quiz_slot->>'tag' is not null and question->>'tag' is distinct from quiz_slot->>'tag')
          or (level.level_number <= 5 and question->>'kind' <> 'sequence'
              and (question->>'difficulty')::integer > 2) then
        raise exception 'Invalid campaign question' using errcode = '22023';
      end if;
      seen_ids := array_append(seen_ids, event_key);
      response := event->'response';
      if response is null or response = 'null'::jsonb then
        outcome := 'unanswered';
      else
        if missing_count > 0 or lives <= 0 then
          raise exception 'Answer after quiz ended' using errcode = '22023';
        end if;
        parts := case jsonb_typeof(question->'answer')
          when 'array' then jsonb_array_length(question->'answer')
          when 'object' then (select count(*) from jsonb_object_keys(question->'answer'))
          else 1 end;
        correct_parts := ecosort_private.campaign_quiz_parts(question, response);
        outcome := case when correct_parts = parts then 'correct' else 'incorrect' end;
      end if;
      selected_outcome := event->>'mark';
    else
      if lives <= 0 or not coalesce(pool ? (event->>'itemId'), false) then
        raise exception 'Invalid campaign item' using errcode = '22023';
      end if;
      if level.mode = 'catcher' then
        event_key := event->>'runtimeId';
        if event_key is null or event_key !~ '^[0-9]+$' or event_key = any(seen_ids) then
          raise exception 'Invalid Catcher item identifier' using errcode = '22023';
        end if;
        seen_ids := array_append(seen_ids, event_key);
      end if;
      if published_catalog is null then
        select case level.mode when 'catcher' then i.catcher_bin else i.maze_bin end
        into expected from ecosort_private.campaign_items i where i.item_id = event->>'itemId';
      else
        expected := published_catalog->'items'->(event->>'itemId')->>
          (case level.mode when 'catcher' then 'category' else 'mazeBin' end);
      end if;
      selected := event->>'selected';
      if expected is null or (selected is not null and not (
        case level.mode when 'catcher' then selected in ('biodegradable','recyclable','residual','special')
          else selected in ('paper','organic','plastic','glass','metal') end
      )) then
        raise exception 'Invalid sorting destination' using errcode = '22023';
      end if;
      outcome := case when selected = expected then 'correct'
        when selected is not null then 'incorrect'
        when level.mode = 'catcher' then 'missed' else 'unfinished' end;
      selected_outcome := event->>'outcome';
    end if;
    if outcome is distinct from selected_outcome then
      raise exception 'Gameplay evidence does not match its result' using errcode = '22023';
    end if;
    case outcome
      when 'correct' then
        correct_count := correct_count + 1;
        combo := combo + 1;
        select coalesce((select value::numeric from jsonb_each_text(scoring->'combo')
          where key::integer <= combo order by key::integer desc limit 1), 1) into multiplier;
        score := score + round((scoring->>'correct')::integer * multiplier)::integer;
      when 'incorrect' then
        wrong_count := wrong_count + 1;
        combo := 0;
        lives := lives - (scoring->>'incorrectLifeCost')::integer;
        score := greatest(0, score - (scoring->>'incorrectPenalty')::integer
          + case when parts > 1 and (rules->>'partial')::boolean
            then (scoring->>'correct')::integer * correct_parts / parts else 0 end);
      when 'missed' then
        missing_count := missing_count + 1;
        combo := 0;
        score := greatest(0, score - (scoring->>'missedPenalty')::integer);
        lives := lives - (scoring->>'missedLifeCost')::integer;
      else
        missing_count := missing_count + 1;
        if outcome = 'unfinished' and event_position + 1 <> event_count then
          raise exception 'Invalid unfinished delivery' using errcode = '22023';
        end if;
    end case;
    if (event->>case level.mode when 'quiz' then 'points' else 'scoreChange' end)::integer
        is distinct from score - score_before then
      raise exception 'Invalid action score' using errcode = '22023';
    end if;
    event_position := event_position + 1;
  end loop;

  accuracy_total := correct_count + wrong_count
    + case when level.mode = 'catcher' then missing_count else 0 end;
  accuracy_percent := coalesce(100.0 * correct_count / nullif(accuracy_total, 0), 0);
  passed := lives > 0 and score >= (rules->>'score')::integer
    and accuracy_percent >= (rules->>'accuracy')::numeric
    and correct_count >= (rules->>'minimumCorrect')::integer
    and case level.mode
      when 'catcher' then event_count >= (rules->>'minimumProcessed')::integer
      when 'quiz' then missing_count = 0 else true end;
  if completed is distinct from passed then
    raise exception 'Session status does not match campaign objectives' using errcode = '22023';
  end if;
  if not completed and lives > 0
      and not (level.mode = 'quiz' and missing_count = 0)
      and not coalesce(duration >= (rules->>'seconds')::integer * 1000, false) then
    raise exception 'Session ended before a terminal result' using errcode = '22023';
  end if;
  if passed then
    score := score + round((scoring->>'accuracyBonus')::integer * accuracy_percent / 100)::integer;
    stars := 1;
    if level.mode = 'quiz' then
      stars := case when correct_count = event_count then 3
        when accuracy_percent >= 85 and lives >= 2 then 2 else 1 end;
    else
      for threshold in select value from jsonb_array_elements(rules->'stars') loop
        star_index := star_index + 1;
        if score >= (threshold->>0)::integer and accuracy_percent >= (threshold->>1)::numeric
            and lives >= (threshold->>2)::integer then
          stars := star_index;
        end if;
      end loop;
    end if;
  end if;
  if score is distinct from (submission->>'score')::integer
      or stars is distinct from (submission->>'stars')::integer
      or lives is distinct from (payload->>case when level.mode = 'quiz' then 'energy'
        else 'remainingLives' end)::integer
      or (level.mode <> 'quiz' and (
        correct_count is distinct from (payload->>'correct')::integer
        or wrong_count is distinct from (payload->>'incorrect')::integer
        or missing_count is distinct from (payload->>case when level.mode = 'maze' then 'unfinished'
          else 'missed' end)::integer
      )) then
    raise exception 'Campaign totals do not match gameplay evidence' using errcode = '22023';
  end if;

  select coalesce((
    select p.attempts from ecosort_private.campaign_progress p
    where p.player_id = player and p.level_id = level.level_id
  ), 0) + 1 into attempt;
  xp := case when completed and not exists (
    select 1 from ecosort_private.campaign_progress p
    where p.player_id = player and p.level_id = level.level_id and p.first_clear_at is not null
  ) then level.clear_xp else 0 end;

  response_receipt := jsonb_build_object(
    'id', session_key, 'levelId', level.level_id, 'score', score, 'stars', stars,
    'completed', completed, 'at', wall_end, 'xp', xp,
    'result', (payload - 'dailyEligible') || jsonb_build_object(
      'startedAt', wall_start, 'accuracy', round(accuracy_percent, 2), 'attempt', attempt
    )
  );
  insert into ecosort_private.campaign_sessions (
    player_id, session_id, level_id, completed, started_at, ended_at, duration_ms,
    score, correct, incorrect, unanswered, accuracy, accuracy_total, stars, xp,
    attempt_number, submission, receipt
  ) values (
    player, session_key, level.level_id, completed, wall_start, wall_end, duration,
    score, correct_count, wrong_count, missing_count, round(accuracy_percent, 2),
    accuracy_total, stars, xp, attempt, submission, response_receipt
  );
  insert into ecosort_private.campaign_progress as p values (
    player, level.level_id, attempt, case when completed then wall_end end, score, stars, xp
  ) on conflict (player_id, level_id) do update set
    attempts = excluded.attempts,
    first_clear_at = least(p.first_clear_at, excluded.first_clear_at),
    best_score = greatest(p.best_score, excluded.best_score),
    best_stars = greatest(p.best_stars, excluded.best_stars),
    xp = p.xp + excluded.xp;
  return response_receipt;
exception when invalid_text_representation or invalid_datetime_format
    or datetime_field_overflow or numeric_value_out_of_range then
  raise exception 'Invalid campaign result values' using errcode = '22023';
end;
$$;

alter function public.ecosort_archive_content() set schema ecosort_private;
create function public.ecosort_archive_content() returns jsonb
language sql stable security definer set search_path = '' as $$
  select ecosort_private.ecosort_archive_content() || jsonb_build_object(
    'specimenCatalog', coalesce((
      select jsonb_object_agg(w.id, jsonb_build_object(
        'name', w.published->'name', 'description', w.published->'description',
        'category', w.published->'category', 'guidance', w.published->'guidance',
        'image', w.published->'image', 'mazeBin', w.published->'mazeBin'
      )) from ecosort_private.waste_items w
      where w.published->'guide' = 'true'::jsonb
    ), '{}'::jsonb)
  );
$$;
revoke all on function ecosort_private.ecosort_archive_content(), public.ecosort_archive_content()
  from public, anon, authenticated;
grant execute on function public.ecosort_archive_content() to anon, authenticated;

create view ecosort_private.archive_specimen_evidence as
with campaign as (
  select s.player_id, s.ended_at as observed_at, l.mode, s.receipt->'result' as payload
  from ecosort_private.campaign_sessions s
  join ecosort_private.campaign_levels l on l.level_id = s.level_id
), campaign_quiz as (
  select s.player_id, s.observed_at, q.question_id, q.rules, outcome
  from campaign s
  cross join lateral jsonb_array_elements(s.payload->'outcomes') evidence(outcome)
  join ecosort_private.campaign_questions q on q.question_id = outcome->>'questionId'
    and q.version = (outcome->>'version')::integer
  where s.mode = 'quiz' and outcome->>'mark' in ('correct', 'incorrect')
), pilot as (
  select a.player_id, a.submitted_at as observed_at, a.snapshot, a.response, a.correct
  from ecosort_private.quiz_attempts a where a.submitted_at is not null and a.correct is not null
), evidence as (
  select s.player_id, s.observed_at, activity->>'itemId' as item_id,
    case activity->>'outcome' when 'correct' then true when 'incorrect' then false end as correct
  from campaign s
  cross join lateral jsonb_array_elements(s.payload->(
    case s.mode when 'catcher' then 'events' when 'maze' then 'deliveries' end
  )) actions(activity)
  where s.mode in ('catcher', 'maze')
  union all
  select player_id, observed_at, substring(question_id from position('-' in question_id) + 1),
    outcome->>'mark' = 'correct'
  from campaign_quiz where rules->>'kind' in ('visual', 'material')
  union all
  select q.player_id, q.observed_at, pair.key, pair.value = q.outcome->'response'->pair.key
  from campaign_quiz q
  cross join lateral jsonb_each(
    case when q.rules->>'kind' = 'matching' then q.rules->'answer' else '{}'::jsonb end
  ) pair
  union all
  select player_id, observed_at, snapshot->>'itemId', correct
  from pilot where snapshot->>'kind' in ('visual', 'material')
  union all
  select p.player_id, p.observed_at, pair.key, pair.value = p.response->pair.key
  from pilot p
  cross join lateral jsonb_each(
    case when p.snapshot->>'kind' = 'matching' then p.snapshot #> '{task,answers}' else '{}'::jsonb end
  ) pair
  where p.response ? pair.key
)
select e.player_id, e.item_id, count(*) encounters, count(e.correct) attempts,
  count(*) filter (where e.correct) correct, max(e.observed_at) last_seen,
  count(e.correct) >= 5 and count(*) filter (where e.correct) >= 3
    and count(*) filter (where e.correct) * 5 >= count(e.correct) * 4 as mastered
from evidence e join auth.users u on u.id = e.player_id
where e.item_id ~ '^[a-z0-9][a-z0-9_-]{0,63}$' and u.is_anonymous is not true
  and not exists (select 1 from ecosort_private.admins a where a.user_id = e.player_id)
group by e.player_id, e.item_id;
revoke all on ecosort_private.archive_specimen_evidence from public, anon, authenticated;

create or replace function public.ecosort_archive_admin_analytics() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return (
    with evidence as (
      select * from ecosort_private.archive_specimen_evidence
    ), grouped as (
      select item_id, count(*) players, sum(encounters) encounters, sum(attempts) attempts,
        sum(correct) correct, count(*) filter (where mastered) mastered_players, max(last_seen) last_seen
      from evidence group by item_id
    )
    select jsonb_build_object(
      'source', 'campaignAndPilot',
      'players', (select count(distinct player_id) from evidence),
      'masteredPlayers', (select count(distinct player_id) from evidence where mastered),
      'specimens', coalesce(jsonb_agg(jsonb_build_object(
        'id', item_id, 'players', players, 'encounters', encounters, 'attempts', attempts,
        'correct', correct, 'masteredPlayers', mastered_players, 'lastSeen', last_seen
      ) order by item_id), '[]'::jsonb)
    ) from grouped
  );
end;
$$;

alter function public.ecosort_players_admin_profile(uuid) rename to ecosort_players_management_profile;
alter function public.ecosort_players_management_profile(uuid) set schema ecosort_private;
create function public.ecosort_players_admin_profile(player_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  player_profile jsonb;
  history jsonb;
  specimens jsonb;
begin
  player_profile := ecosort_private.ecosort_players_management_profile(player_id);
  select coalesce(jsonb_agg(
    case when s.receipt->'result' ? 'catalogVersion' then
      jsonb_set(entry.record, '{fields,Catalog version}', s.receipt->'result'->'catalogVersion')
    else entry.record end order by entry.position
  ), '[]'::jsonb) into history
  from jsonb_array_elements(player_profile #> '{sections,gameHistory}')
    with ordinality as entry(record, position)
  left join ecosort_private.campaign_sessions s
    on s.player_id = ecosort_players_admin_profile.player_id
    and s.session_id = entry.record #>> '{fields,Session ID}';
  select coalesce(jsonb_agg(jsonb_build_object(
    'title', coalesce(w.published->>'name', w.draft->>'name', evidence.item_id),
    'fields', jsonb_build_object(
      'Specimen ID', evidence.item_id,
      'Encounters', evidence.encounters,
      'Sorting or answer attempts', evidence.attempts,
      'Correct', evidence.correct,
      'Last encountered', evidence.last_seen,
      'Mastery', case when evidence.mastered then 'Mastered'
        when evidence.attempts > 0 then 'Learning' else 'Discovered' end
    )
  ) order by evidence.last_seen desc, evidence.item_id), '[]'::jsonb)
  into specimens
  from ecosort_private.archive_specimen_evidence evidence
  left join ecosort_private.waste_items w on w.id = evidence.item_id
  where evidence.player_id = ecosort_players_admin_profile.player_id;
  return jsonb_set(
    jsonb_set(player_profile, '{sections,gameHistory}', history),
    '{sections,ecoArchive}', specimens
  );
end;
$$;
revoke all on function public.ecosort_players_admin_profile(uuid),
  ecosort_private.ecosort_players_management_profile(uuid) from public, anon, authenticated;
grant execute on function public.ecosort_players_admin_profile(uuid) to authenticated;

revoke all on function ecosort_private.waste_release_snapshot(),
  public.ecosort_waste_catalog(), public.ecosort_waste_admin_library(),
  public.ecosort_waste_admin_save(text, integer, jsonb, text) from public, anon, authenticated;
grant execute on function public.ecosort_waste_catalog() to anon, authenticated;
grant execute on function public.ecosort_waste_admin_library(),
  public.ecosort_waste_admin_save(text, integer, jsonb, text) to authenticated;

commit;
