ALTER POLICY "Authenticated users can view solar systems" ON public.solar_systems TO authenticated USING (user_id = (select auth.uid()) OR user_id IN (SELECT id FROM public.profiles));
ALTER POLICY "Authenticated users can view galaxy customizations" ON public.galaxy_customizations TO authenticated USING (user_id = (select auth.uid()) OR user_id IN (SELECT id FROM public.profiles));
ALTER POLICY "Authenticated users can view planet customizations" ON public.planet_customizations TO authenticated USING (user_id = (select auth.uid()) OR user_id IN (SELECT id FROM public.profiles));
ALTER POLICY "Authenticated users can view moon customizations" ON public.moon_customizations TO authenticated USING (user_id = (select auth.uid()) OR user_id IN (SELECT id FROM public.profiles));

-- The old service policy applied to signed-in users too, bypassing read restrictions.
ALTER POLICY "Service role full access" ON public.user_subscriptions TO service_role USING (true) WITH CHECK (true);
ALTER POLICY "Anyone can check founder status" ON public.user_subscriptions TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin_or_moderator()));

-- Expose only the badge for profiles the caller is permitted to view.
CREATE OR REPLACE FUNCTION public.visible_profile_founder_badge(_profile_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT (auth.uid() IS NOT NULL) AND EXISTS (
    SELECT 1 FROM public.user_subscriptions s JOIN public.profiles p ON p.id = s.user_id
    WHERE p.id = _profile_id AND s.founder_status = true
    AND (p.id = auth.uid() OR public.is_admin_or_moderator() OR p.is_private = false
      OR EXISTS (SELECT 1 FROM public.friendships f WHERE f.status = 'accepted' AND f.is_follow = false
        AND ((f.requester_id = auth.uid() AND f.addressee_id = p.id)
          OR (f.addressee_id = auth.uid() AND f.requester_id = p.id))))
  );
$$;
REVOKE EXECUTE ON FUNCTION public.visible_profile_founder_badge(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.visible_profile_founder_badge(uuid) TO authenticated, service_role;

CREATE INDEX IF NOT EXISTS idx_campaign_participants_user_campaign ON public.campaign_participants (user_id, campaign_id);
-- A narrowly scoped membership helper avoids self-referential participant policies.
CREATE OR REPLACE FUNCTION public.readable_participant_campaign_ids()
RETURNS SETOF uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT c.id FROM public.campaigns c WHERE auth.uid() IS NOT NULL AND (
    c.creator_id = auth.uid() OR public.is_admin_or_moderator()
    OR EXISTS (SELECT 1 FROM public.campaign_participants cp WHERE cp.campaign_id = c.id AND cp.user_id = auth.uid() AND cp.is_active = true)
    OR (c.status = 'recruiting' AND (c.visibility = 'public'
      OR (c.visibility = 'friends' AND EXISTS (SELECT 1 FROM public.friendships f
        WHERE f.status = 'accepted' AND f.is_follow = false
          AND ((f.requester_id = auth.uid() AND f.addressee_id = c.creator_id)
            OR (f.addressee_id = auth.uid() AND f.requester_id = c.creator_id))))))
  );
$$;
REVOKE EXECUTE ON FUNCTION public.readable_participant_campaign_ids() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.readable_participant_campaign_ids() TO authenticated, service_role;
ALTER POLICY "Anyone can view participants" ON public.campaign_participants TO authenticated USING (user_id = (select auth.uid()) OR campaign_id IN (select public.readable_participant_campaign_ids()));

ALTER POLICY "Battle creators can create invitations" ON public.battle_invitations TO authenticated WITH CHECK (
  status = 'pending' AND (select auth.uid()) IS NOT NULL AND (
    (select public.is_admin_or_moderator()) OR EXISTS (
      SELECT 1 FROM public.battles b JOIN public.battle_participants bp ON bp.battle_id = b.id
      JOIN public.characters c ON c.id = bp.character_id
      WHERE b.id = battle_invitations.battle_id AND b.status = 'pending'
        AND bp.turn_order = 1 AND c.user_id = (select auth.uid())
    )
  )
);
ALTER POLICY "Anyone authenticated can view votes" ON public.suggestion_votes TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin_or_moderator()));
CREATE INDEX IF NOT EXISTS idx_suggestion_votes_user_suggestion ON public.suggestion_votes (user_id, suggestion_id);