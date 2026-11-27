\set ON_ERROR_STOP on
BEGIN;
-- All fixtures and temporary privacy changes are rolled back at the end.
CREATE TEMP TABLE security_fixture AS
SELECT id, row_number() OVER (ORDER BY id) AS n FROM public.profiles
WHERE NOT public.has_role(id, 'admin') AND NOT public.has_role(id, 'moderator') LIMIT 2;
DO $$ BEGIN
  IF (SELECT count(*) FROM security_fixture) <> 2 THEN RAISE EXCEPTION 'Two non-admin accounts required'; END IF;
END $$;
CREATE TEMP TABLE security_ids (kind text PRIMARY KEY, id uuid DEFAULT gen_random_uuid());
INSERT INTO security_ids(kind) VALUES ('solar'),('galaxy'),('planet'),('moon'),('campaign'),('character'),('other_character'),('battle'),('suggestion');
GRANT SELECT ON security_fixture, security_ids TO authenticated;
UPDATE public.profiles SET is_private = true WHERE id IN (SELECT id FROM security_fixture);
DELETE FROM public.friendships WHERE requester_id IN (SELECT id FROM security_fixture) AND addressee_id IN (SELECT id FROM security_fixture);
INSERT INTO public.solar_systems(id,user_id,name) SELECT s.id,u.id,'Security fixture system' FROM security_ids s,security_fixture u WHERE s.kind='solar' AND u.n=1;
INSERT INTO public.galaxy_customizations(id,user_id) SELECT s.id,u.id FROM security_ids s,security_fixture u WHERE s.kind='galaxy' AND u.n=1 ON CONFLICT(user_id) DO UPDATE SET id=EXCLUDED.id;
INSERT INTO public.planet_customizations(id,user_id,planet_name) SELECT s.id,u.id,'Security fixture planet' FROM security_ids s,security_fixture u WHERE s.kind='planet' AND u.n=1;
INSERT INTO public.moon_customizations(id,user_id,planet_name,moon_name) SELECT s.id,u.id,'Security fixture planet','Security fixture moon' FROM security_ids s,security_fixture u WHERE s.kind='moon' AND u.n=1;
INSERT INTO public.characters(id,user_id,name) SELECT s.id,u.id,'Security fixture host' FROM security_ids s,security_fixture u WHERE s.kind='character' AND u.n=1;
INSERT INTO public.characters(id,user_id,name) SELECT s.id,u.id,'Security fixture visitor' FROM security_ids s,security_fixture u WHERE s.kind='other_character' AND u.n=2;
INSERT INTO public.campaigns(id,creator_id,name,visibility) SELECT s.id,u.id,'Security fixture campaign','private' FROM security_ids s,security_fixture u WHERE s.kind='campaign' AND u.n=1;
INSERT INTO public.campaign_participants(campaign_id,character_id,user_id) SELECT s.id,c.id,u.id FROM security_ids s,security_ids c,security_fixture u WHERE s.kind='campaign' AND c.kind='character' AND u.n=1;
INSERT INTO public.battles(id,status,battle_mode,max_players) SELECT id,'pending','pvp',3 FROM security_ids WHERE kind='battle';
INSERT INTO public.battle_participants(battle_id,character_id,turn_order) SELECT b.id,c.id,1 FROM security_ids b,security_ids c WHERE b.kind='battle' AND c.kind='character';
INSERT INTO public.suggestions(id,user_id,username,title,body,category) SELECT s.id,u.id,'Security fixture','Security fixture','Shared community idea','other' FROM security_ids s,security_fixture u WHERE s.kind='suggestion' AND u.n=1;
INSERT INTO public.suggestion_votes(suggestion_id,user_id) SELECT s.id,u.id FROM security_ids s,security_fixture u WHERE s.kind='suggestion' AND u.n=1;
UPDATE public.user_subscriptions SET founder_status=true WHERE user_id=(SELECT id FROM security_fixture WHERE n=1);
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM security_fixture WHERE n=2),true);
SELECT set_config('request.jwt.claims',json_build_object('sub',(SELECT id FROM security_fixture WHERE n=2),'role','authenticated')::text,true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  IF EXISTS(SELECT 1 FROM public.solar_systems WHERE id=(SELECT id FROM security_ids WHERE kind='solar')) THEN RAISE EXCEPTION 'Private solar system leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.galaxy_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='galaxy')) THEN RAISE EXCEPTION 'Private galaxy leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.planet_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='planet')) THEN RAISE EXCEPTION 'Private planet leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.moon_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='moon')) THEN RAISE EXCEPTION 'Private moon leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.user_subscriptions WHERE user_id=(SELECT id FROM security_fixture WHERE n=1)) THEN RAISE EXCEPTION 'Another subscription leaked'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.user_subscriptions WHERE user_id=auth.uid()) THEN RAISE EXCEPTION 'Own subscription inaccessible'; END IF;
  IF public.visible_profile_founder_badge((SELECT id FROM security_fixture WHERE n=1)) THEN RAISE EXCEPTION 'Private founder badge leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.campaign_participants WHERE campaign_id=(SELECT id FROM security_ids WHERE kind='campaign')) THEN RAISE EXCEPTION 'Private participants leaked'; END IF;
  IF EXISTS(SELECT 1 FROM public.suggestion_votes WHERE suggestion_id=(SELECT id FROM security_ids WHERE kind='suggestion')) THEN RAISE EXCEPTION 'Another voter history leaked'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.suggestions WHERE id=(SELECT id FROM security_ids WHERE kind='suggestion')) THEN RAISE EXCEPTION 'Intentional community feed broken'; END IF;
  BEGIN
    INSERT INTO public.battle_invitations(battle_id,user_id) SELECT b.id,u.id FROM security_ids b,security_fixture u WHERE b.kind='battle' AND u.n=1;
    RAISE EXCEPTION 'Non-host invitation accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
-- Verify public-profile sharing and public recruiting preserve legitimate reads.
UPDATE public.profiles SET is_private=false WHERE id=(SELECT id FROM security_fixture WHERE n=1);
UPDATE public.campaigns SET visibility='public' WHERE id=(SELECT id FROM security_ids WHERE kind='campaign');
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  IF NOT EXISTS(SELECT 1 FROM public.solar_systems WHERE id=(SELECT id FROM security_ids WHERE kind='solar')) THEN RAISE EXCEPTION 'Public world sharing broken'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.galaxy_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='galaxy')) THEN RAISE EXCEPTION 'Public galaxy sharing broken'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.planet_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='planet')) THEN RAISE EXCEPTION 'Public planet sharing broken'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.moon_customizations WHERE id=(SELECT id FROM security_ids WHERE kind='moon')) THEN RAISE EXCEPTION 'Public moon sharing broken'; END IF;
  IF NOT public.visible_profile_founder_badge((SELECT id FROM security_fixture WHERE n=1)) THEN RAISE EXCEPTION 'Public founder badge broken'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.campaign_participants WHERE campaign_id=(SELECT id FROM security_ids WHERE kind='campaign')) THEN RAISE EXCEPTION 'Public recruiting participants inaccessible'; END IF;
END $$;
RESET ROLE;
-- Private campaign members still see the whole party, not only themselves.
UPDATE public.campaigns SET visibility='private' WHERE id=(SELECT id FROM security_ids WHERE kind='campaign');
INSERT INTO public.campaign_participants(campaign_id,character_id,user_id) SELECT s.id,c.id,u.id FROM security_ids s,security_ids c,security_fixture u WHERE s.kind='campaign' AND c.kind='other_character' AND u.n=2;
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  IF (SELECT count(*) FROM public.campaign_participants WHERE campaign_id=(SELECT id FROM security_ids WHERE kind='campaign')) <> 2 THEN RAISE EXCEPTION 'Party access broken'; END IF;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM security_fixture WHERE n=1),true);
SELECT set_config('request.jwt.claims',json_build_object('sub',(SELECT id FROM security_fixture WHERE n=1),'role','authenticated')::text,true);
SET LOCAL ROLE authenticated;
DO $$ BEGIN
  IF NOT EXISTS(SELECT 1 FROM public.suggestion_votes WHERE suggestion_id=(SELECT id FROM security_ids WHERE kind='suggestion')) THEN RAISE EXCEPTION 'Own vote inaccessible'; END IF;
  INSERT INTO public.battle_invitations(battle_id,user_id) SELECT b.id,u.id FROM security_ids b,security_fixture u WHERE b.kind='battle' AND u.n=2;
  IF NOT EXISTS(SELECT 1 FROM public.battle_invitations WHERE battle_id=(SELECT id FROM security_ids WHERE kind='battle')) THEN RAISE EXCEPTION 'Host invite readback broken'; END IF;
END $$;
RESET ROLE;
ROLLBACK;
\echo Selected security access tests passed; all fixtures rolled back.