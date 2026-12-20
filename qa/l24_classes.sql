-- Recette Karanta V3 uniquement. Les salles et replays restent hébergés par leur fournisseur.
do $$begin if not exists(select from public.cohorts where id='2e887777-dd60-4d09-b116-47720856fe51' and name='Recette V3 • Famille pilote') then raise exception 'QA uniquement';end if;end$$;

create table private.qa24_groups(
 id uuid primary key references public.cohorts on delete cascade,
 invite text unique not null default upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
 pilot boolean not null default false);
insert into private.qa24_groups(id,pilot) values('2e887777-dd60-4d09-b116-47720856fe51',true);
create table private.qa24_requests(
 group_id uuid references private.qa24_groups on delete cascade,
 learner uuid references public.learner_profiles on delete cascade,
 requested_by uuid not null, primary key(group_id,learner));
create table private.qa24_lessons(
 id uuid primary key references public.live_sessions on delete cascade,
 task text check(length(task)<=1500));
create table private.qa24_voice(
 id uuid primary key default gen_random_uuid(), lesson uuid not null references private.qa24_lessons,
 learner uuid not null references public.learner_profiles, path text unique not null, sent_at timestamptz not null default now(),
 sender uuid not null, correction text unique, corrected_by uuid, corrected_at timestamptz);
create index qa24_voice_work on private.qa24_voice(lesson,learner,sent_at);
alter table private.qa24_groups enable row level security;
alter table private.qa24_requests enable row level security;
alter table private.qa24_lessons enable row level security;
alter table private.qa24_voice enable row level security;
revoke all on private.qa24_groups,private.qa24_requests,private.qa24_lessons,private.qa24_voice from public,anon,authenticated;

create function private.qa24_teacher(g uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from private.qa24_groups q join public.cohorts c on c.id=q.id
 where q.id=g and c.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee'
 and (private.qa23_member()).kind='teacher' and private.can_teach_cohort(g)
 and exists(select from public.cohort_memberships cm where cm.cohort_id=g and cm.user_id=auth.uid() and cm.role='teacher' and cm.status='active'))
$$;
create function private.qa24_family(l uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.learner_profiles p join public.profiles pr on pr.id=p.profile_id
 join public.organization_memberships m on m.organization_id=p.organization_id and m.user_id=auth.uid() and m.status='active'
 where p.id=l and pr.status='active' and p.status='active' and p.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee'
 and private.can_act_as_profile(p.profile_id) and ((p.user_id=auth.uid() and m.role='learner') or (p.guardian_user_id=auth.uid() and m.role='parent')))
$$;
create function private.qa24_audio(pathname text,writing boolean) returns boolean language sql stable security definer set search_path='' as $$
 select pathname ~ '^qa24/[a-f0-9-]{36}/[a-f0-9-]{36}/(work|reply)/[a-f0-9-]{36}[.](webm|mp3|m4a|ogg|wav)$' and exists(
 select from public.live_sessions s join private.qa24_lessons x on x.id=s.id
 join public.cohorts c on c.id=s.cohort_id
 join public.learner_cohort_memberships lm on lm.cohort_id=c.id and lm.status='active'
 where s.id::text=split_part(pathname,'/',2) and lm.learner_id::text=split_part(pathname,'/',3)
 and s.status<>'cancelled' and nullif(x.task,'') is not null
 and case when writing then c.status='active' and case when split_part(pathname,'/',4)='reply' then private.qa24_teacher(c.id) else private.qa24_family(lm.learner_id) end
 else (private.qa24_teacher(c.id) or private.qa24_family(lm.learner_id))
 and exists(select from private.qa24_voice v where v.lesson=s.id and v.learner=lm.learner_id and pathname in(v.path,v.correction)) end)
$$;
revoke all on function private.qa24_teacher(uuid), private.qa24_family(uuid),private.qa24_audio(text,boolean) from public,anon,authenticated;
grant execute on function private.qa24_audio(text,boolean) to authenticated;
create policy qa24_audio_insert on storage.objects for insert to authenticated with check(
 bucket_id='homework' and private.qa24_audio(name,true) and owner_id=auth.uid()::text);
create policy qa24_audio_read on storage.objects for select to authenticated using(
 bucket_id='homework' and private.qa24_audio(name,false));

create function public.qa_classes_v3(op text default 'list',p jsonb default '{}') returns jsonb language plpgsql security definer set search_path='' as $$
declare
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 actor uuid:=auth.uid(); staff boolean:=coalesce((private.qa23_member()).kind='teacher',false);
 g uuid:=(p->>'group')::uuid; l uuid:=(p->>'learner')::uuid; sid uuid:=(p->>'lesson')::uuid;
 me uuid; target public.cohorts; meet public.live_sessions; data jsonb; v_file text:=p->>'path';
 title text:=btrim(p->>'title'); link text:=nullif(btrim(p->>'link'),''); dt timestamptz:=(p->>'start')::timestamptz;
 minutes integer:=(p->>'minutes')::integer; person uuid; extra uuid; code text;
begin
 if actor is null then raise exception 'Connexion requise';end if;
 if not staff then
 select lp.id into me from public.learner_profiles lp where private.qa24_family(lp.id)
 and (p->>'profile' is null or lp.profile_id=(p->>'profile')::uuid) order by (lp.user_id=actor) desc limit 1;
 if me is null then raise exception 'Profil élève requis';end if;
 l:=me;
 end if;
 if op='list' then
 select jsonb_build_object('teacher',staff,'me',me,
 'pending',coalesce((select jsonb_agg(c.name) from private.qa24_requests r join public.cohorts c on c.id=r.group_id where r.learner=me),'[]'),
 'pool',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from public.learner_profiles lp where lp.status='active' and exists(select from public.learner_cohort_memberships lm where lm.learner_id=lp.id and lm.status='active' and private.qa24_teacher(lm.cohort_id))),'[]') else '[]'::jsonb end,
 'groups',coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.name,'pilot',q.pilot,'active',c.status='active','code',case when staff then q.invite end,
 'requests',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from private.qa24_requests r join public.learner_profiles lp on lp.id=r.learner where r.group_id=c.id),'[]') else '[]'::jsonb end,
 'members',coalesce((select jsonb_agg(jsonb_build_object('name',lp.full_name,'id',lp.id) order by lp.full_name) from public.learner_cohort_memberships lm join public.learner_profiles lp on lp.id=lm.learner_id where lm.cohort_id=c.id and lm.status='active' and (staff or lp.id=me)),'[]'),
 'lessons',coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'title',s.title,'start',s.starts_at,'end',s.ends_at,'status',s.status,'task',x.task,
 'link',case when s.status in ('scheduled','live','rescheduled') then s.join_url end,
 'replay',case when s.recording_status='ready' and s.status='completed' then s.replay_url end,
 'roll',coalesce((select jsonb_agg(jsonb_build_object('learner',lm.learner_id,'status',a.status,'absence',r.id is not null,
 'work',coalesce((select jsonb_agg(jsonb_build_object('id',v.id,'path',v.path,'reply',v.correction,'date',v.sent_at) order by v.sent_at desc)
 from private.qa24_voice v where v.learner=lm.learner_id and v.lesson=s.id),'[]')))
 from public.learner_cohort_memberships lm left join public.session_attendance a on a.live_session_id=s.id and a.learner_id=lm.learner_id
 left join public.session_absence_reports r on r.live_session_id=s.id and r.learner_id=lm.learner_id
 where lm.cohort_id=c.id and lm.status='active' and (staff or lm.learner_id=me)),'[]'))
 order by s.starts_at) from public.live_sessions s join private.qa24_lessons x on x.id=s.id where s.cohort_id=c.id and s.organization_id=org),'[]'))
 order by c.created_at desc) from public.cohorts c join private.qa24_groups q on q.id=c.id where c.organization_id=org and
 ((staff and private.qa24_teacher(c.id)) or exists(select from public.learner_cohort_memberships lm where lm.cohort_id=c.id and lm.status='active' and lm.learner_id=me))),'[]')) into data;
 return data;
 end if;
 if op='create' and staff then
 if length(title) not between 2 and 100 then raise exception 'Nom de classe invalide';end if;
 select id into strict person from public.profiles where auth_user_id=actor and organization_id=org and status='active';
 insert into public.cohorts(name,teacher_id,organization_id,status,is_public,enrollment_status,timezone)
 values(title,person,org,'active',false,'closed','Europe/Paris') returning id into g;
 insert into private.qa24_groups(id) values(g);
 return jsonb_build_object('id',g);
 elsif op='request' and not staff then
 select q.id into strict g from private.qa24_groups q join public.cohorts c on c.id=q.id where q.invite=upper(trim(p->>'code')) and c.status='active' and not q.pilot for update of c;
 if exists(select from public.learner_cohort_memberships where cohort_id=g and learner_id=me and status='active') then raise exception 'Inscription déjà active';end if;
 insert into private.qa24_requests values(g,me,actor) on conflict do nothing;
 return '{}';
 end if;
 select c.* into strict target from public.cohorts c join private.qa24_groups q on q.id=c.id where c.id=g and c.organization_id=org for update of c;
 if staff and not private.qa24_teacher(g) then raise exception 'Classe non attribuée';end if;
 if not staff and not exists(select from public.learner_cohort_memberships where cohort_id=g and learner_id=me and status='active') then raise exception 'Inscription requise';end if;
 if staff and op in ('archive','restore','rename','rotate','admit','reject','remove') then
 if exists(select from private.qa24_groups where id=g and pilot) then raise exception 'Classe pilote protégée';end if;
 if op='archive' then
 if exists(select from public.live_sessions where cohort_id=g and status in ('scheduled','live','rescheduled')) then raise exception 'Clôturez ou annulez les séances prévues';end if;
 update public.cohorts set status='archived' where id=g;
 elsif op='restore' then update public.cohorts set status='active' where id=g;
 elsif target.status<>'active' then raise exception 'Classe archivée';
 elsif op='rename' and length(title) between 2 and 100 then update public.cohorts set name=title where id=g;
 elsif op='rotate' then update private.qa24_groups set invite=upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)) where id=g;
 elsif op='remove' then update public.learner_cohort_memberships set status='suspended' where cohort_id=g and learner_id=l;
 elsif op in ('admit','reject') then
 if op='admit' then
 if not exists(select from private.qa24_requests where group_id=g and learner=l) and not exists(select from public.learner_cohort_memberships lm where lm.learner_id=l and lm.status='active' and private.qa24_teacher(lm.cohort_id)) then raise exception 'Élève non attribué';end if;
 select profile_id into strict person from public.learner_profiles where id=l and status='active' and organization_id=org;
 insert into public.learner_cohort_memberships(organization_id,cohort_id,learner_id,profile_id,status,created_by) values(org,g,l,person,'active',actor)
 on conflict (cohort_id,learner_id) do update set status='active',joined_at=now();
 end if;
 delete from private.qa24_requests where group_id=g and learner=l;
 else raise exception 'Action non autorisée';end if;
 return '{}';
 end if;
 if target.status<>'active' then raise exception 'Classe archivée';end if;
 if staff and op in ('schedule','reschedule') then
 if dt is null or dt<now()-interval '15 minutes' or minutes is null or minutes not between 10 and 240 then raise exception 'Créneau invalide';end if;
 if link is not null and link !~ '^https://(meet[.]google[.]com|([a-z0-9-]+[.])?zoom[.]us|teams[.]microsoft[.]com)/[^[:space:]]+$' then raise exception 'Lien Meet, Zoom ou Teams requis';end if;
 perform pg_advisory_xact_lock(hashtext(actor::text));
 if op='schedule' then
 insert into public.live_sessions(organization_id,cohort_id,title,provider,join_url,host_user_id,starts_at,ends_at,timezone,status,created_by)
 values(org,g,title,case when link like 'https://meet.google.com/%' then 'google_meet' when link like '%zoom.us/%' then 'zoom' else 'other' end,link,actor,dt,dt+make_interval(mins=>minutes),'Europe/Paris','scheduled',actor) returning id into sid;
 insert into private.qa24_lessons values(sid,nullif(trim(p->>'task'),''));
 else
 update public.live_sessions s set starts_at=dt,ends_at=dt+make_interval(mins=>minutes),status='rescheduled',join_url=link,change_reason='Modification du planning QA',
 provider=case when link like 'https://meet.google.com/%' then 'google_meet' when link like '%zoom.us/%' then 'zoom' else 'other' end
 where s.id=sid and s.cohort_id=g and s.host_user_id=actor and s.status in ('scheduled','rescheduled') and exists(select from private.qa24_lessons x where x.id=sid);
 if not found then raise exception 'Report indisponible';end if;
 end if;
 return jsonb_build_object('id',sid);
 end if;
 select s.* into strict meet from public.live_sessions s join private.qa24_lessons x on x.id=s.id where s.cohort_id=g and s.id=sid and s.status<>'cancelled' for update of s;
 if staff and op='cancel' and meet.status<>'completed' then
 update public.live_sessions set status='cancelled',change_reason='Annulation du cours QA' where id=sid;
 elsif staff and op='finish' and meet.starts_at<=now() then
 update public.live_sessions set status='completed' where id=sid;
 elsif staff and op='replay' and meet.status='completed' and (link is null or (p->>'rights'='true' and link ~ '^https://(youtu[.]be|([a-z0-9-]+[.])?youtube[.]com|drive[.]google[.]com|vimeo[.]com|([a-z0-9-]+[.])?zoom[.]us)/[^[:space:]]+$')) then
 update public.live_sessions set recording_status=case when link is null then 'not_requested' else 'ready' end,replay_url=link where id=sid;
 elsif staff and op='attendance' and meet.starts_at<=now()+interval '15 minutes' and p->>'status' in ('present','late','excused_absence','unexcused_absence') then
 insert into public.session_attendance(organization_id,live_session_id,learner_id,status,recorded_by) values(org,sid,l,p->>'status',actor)
 on conflict (live_session_id,learner_id) do update set status=excluded.status,recorded_at=now();
 elsif not staff and op='absent' and meet.status<>'completed' and meet.ends_at>now() then
 insert into public.session_absence_reports(organization_id,live_session_id,learner_id,reported_by) values(org,sid,l,actor) on conflict do nothing;
 elsif not staff and op='undo' and meet.status<>'completed' and meet.ends_at>now() then
 delete from public.session_absence_reports where live_session_id=sid and learner_id=me and reported_by=actor;
 elsif (staff and op='reply') or (not staff and op='send') then
 if not exists(select from storage.objects o where bucket_id='homework' and name=v_file and owner_id=actor::text
 and private.qa24_audio(o.name,true) and split_part(o.name,'/',2)=sid::text and split_part(o.name,'/',3)=l::text
 and split_part(o.name,'/',4)=case when staff then 'reply' else 'work' end
 and (metadata->>'size')::bigint between 1 and 26214400 and metadata->>'mimetype' like 'audio/%') then raise exception 'Audio non vérifié';end if;
 if staff then
 update private.qa24_voice set correction=v_file,corrected_by=actor,corrected_at=now()
 where id=(p->>'attempt')::uuid and lesson=sid and learner=l and (correction is null or correction=v_file);
 if not found then raise exception 'Correction déjà enregistrée ou devoir introuvable';end if;
 else
 insert into private.qa24_voice(lesson,learner,path,sender) values(sid,l,v_file,actor) on conflict(path) do nothing;
 end if;
 else raise exception 'Action non autorisée ou séance indisponible';end if;
 return '{}';
end$$;
revoke all on function public.qa_classes_v3(text,jsonb) from public,anon;
grant execute on function public.qa_classes_v3(text,jsonb) to authenticated;
-- Lever l’ambiguïté entre la variable et planning_preferences.audience_group.
CREATE OR REPLACE FUNCTION public.check_live_session_conflicts(p_organization_id uuid, p_cohort_id uuid, p_host_user_id uuid, p_starts_at timestamp with time zone, p_ends_at timestamp with time zone, p_session_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(code text, severity text, message text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  target public.cohorts%ROWTYPE;
  enrolled_count integer;
  v_audience_group text;
  local_weekday smallint;
  local_start time;
  local_end time;
BEGIN
  IF NOT (
    private.can_manage_planning(p_organization_id)
    OR (p_cohort_id IS NOT NULL AND private.can_teach_cohort(p_cohort_id))
  ) THEN
    RAISE EXCEPTION 'Accès refusé au contrôle du planning.';
  END IF;
  IF p_ends_at IS NULL OR p_ends_at <= p_starts_at THEN
    RETURN QUERY SELECT 'invalid_range', 'error', 'L’heure de fin doit être après l’heure de début.';
    RETURN;
  END IF;

  SELECT * INTO target FROM public.cohorts
  WHERE id = p_cohort_id AND organization_id = p_organization_id;

  IF p_host_user_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.live_sessions AS session
    WHERE session.organization_id = p_organization_id
      AND session.host_user_id = p_host_user_id
      AND session.id IS DISTINCT FROM p_session_id
      AND session.status IN ('scheduled', 'live', 'rescheduled')
      AND tstzrange(session.starts_at, COALESCE(session.ends_at, session.starts_at + interval '1 hour'), '[)')
        && tstzrange(p_starts_at, p_ends_at, '[)')
  ) THEN
    RETURN QUERY SELECT 'teacher_busy', 'error', 'Ce professeur a déjà une séance sur ce créneau.';
  END IF;

  IF p_cohort_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.live_sessions AS session
    WHERE session.organization_id = p_organization_id
      AND session.cohort_id = p_cohort_id
      AND session.id IS DISTINCT FROM p_session_id
      AND session.status IN ('scheduled', 'live', 'rescheduled')
      AND tstzrange(session.starts_at, COALESCE(session.ends_at, session.starts_at + interval '1 hour'), '[)')
        && tstzrange(p_starts_at, p_ends_at, '[)')
  ) THEN
    RETURN QUERY SELECT 'class_busy', 'error', 'Cette classe a déjà une séance sur ce créneau.';
  END IF;

  IF p_host_user_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.teacher_availabilities AS availability
    WHERE availability.organization_id = p_organization_id
      AND availability.teacher_id = p_host_user_id
      AND availability.availability_type = 'unavailable'
      AND availability.weekday = extract(dow FROM p_starts_at AT TIME ZONE availability.timezone)
      AND (p_starts_at AT TIME ZONE availability.timezone)::time < availability.ends_at
      AND (p_ends_at AT TIME ZONE availability.timezone)::time > availability.starts_at
  ) THEN
    RETURN QUERY SELECT 'teacher_unavailable', 'error', 'Ce créneau est marqué indisponible par le professeur.';
  END IF;

  IF target.id IS NOT NULL THEN
    SELECT count(*) INTO enrolled_count
    FROM public.learner_cohort_memberships
    WHERE cohort_id = p_cohort_id AND status = 'active';
    IF target.max_students IS NOT NULL AND enrolled_count > target.max_students THEN
      RETURN QUERY SELECT 'capacity_exceeded', 'error', 'La capacité maximale de la classe est dépassée.';
    END IF;

    v_audience_group := CASE
      WHEN target.audience = 'child' THEN 'child'
      WHEN target.audience IN ('teen_female', 'teen_male') THEN 'teen'
      WHEN target.audience IN ('adult_female', 'adult_male') THEN 'adult'
      ELSE NULL
    END;
    local_weekday := extract(dow FROM p_starts_at AT TIME ZONE target.timezone);
    local_start := (p_starts_at AT TIME ZONE target.timezone)::time;
    local_end := (p_ends_at AT TIME ZONE target.timezone)::time;
    IF v_audience_group IS NOT NULL AND NOT EXISTS (
      SELECT 1 FROM public.planning_preferences AS preference
      WHERE preference.organization_id = p_organization_id
        AND preference.audience_group = v_audience_group
        AND preference.active
        AND preference.weekday = local_weekday
        AND preference.starts_at <= local_start
        AND preference.ends_at >= local_end
    ) THEN
      RETURN QUERY SELECT 'outside_recommended_hours', 'warning', 'Ce créneau est possible, mais il est en dehors des plages recommandées pour ce public.';
    END IF;
  END IF;
END;
$function$
;

