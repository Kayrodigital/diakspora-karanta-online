-- L2.4.2 — QA uniquement, aucune migration automatique de production.
do $$begin
 if not exists(select from private.qa24_groups q join public.cohorts c on c.id=q.id where q.pilot and c.name='Recette V3 • Famille pilote') then raise exception 'QA uniquement';end if;
end$$;
alter table private.qa24_lessons add column room_url text;
update private.qa24_lessons x set room_url=s.join_url from public.live_sessions s where s.id=x.id;
update public.live_sessions s set join_url=null where s.join_url is not null and exists(select from private.qa24_lessons x where x.id=s.id);
-- Empêcher une écriture directe du lien sur les lignes gérées par V3.
create function private.qa242_no_public_room() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.join_url is not null and exists(select from private.qa24_groups q where q.id=new.cohort_id) then
 raise exception 'Lien privé : utiliser la planification V3';
 end if;
 return new;
end$$;
revoke all on function private.qa242_no_public_room() from public,anon,authenticated;
create trigger qa242_no_public_room before insert or update on public.live_sessions for each row execute function private.qa242_no_public_room();
create or replace function public.qa_classes_v3(op text default 'list',p jsonb default '{}') returns jsonb language plpgsql security definer set search_path='' as $$
declare
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 actor uuid:=auth.uid(); staff boolean:=coalesce((private.qa23_member()).kind='teacher',false);
 g uuid:=(p->>'group')::uuid; l uuid:=(p->>'learner')::uuid; sid uuid:=(p->>'lesson')::uuid;
 me uuid; target public.cohorts; meet public.live_sessions; data jsonb; v_file text:=p->>'path';
 title text:=btrim(p->>'title'); link text:=nullif(btrim(p->>'link'),''); dt timestamptz:=(p->>'start')::timestamptz;
 minutes integer:=(p->>'minutes')::integer; person uuid; extra uuid; code text;
 course uuid:=(p->>'course')::uuid; adult boolean:=false;
begin
 if actor is null then raise exception 'Connexion requise';end if;
 if not staff then
 select lp.id into me from public.learner_profiles lp where private.qa24_family(lp.id)
 and (p->>'profile' is null or lp.profile_id=(p->>'profile')::uuid) order by (lp.user_id=actor) desc limit 1;
 if me is null then raise exception 'Profil élève requis';end if;
 l:=me;
 select coalesce(lp.birth_date<=current_date-interval '18 years',false)
 into adult from public.learner_profiles lp join public.profiles pr on pr.id=lp.profile_id where lp.id=me;
 end if;
 if op='list' then
 select jsonb_build_object('teacher',staff,'me',me,
 'courses',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.title) order by c.title)
 from public.courses c where c.organization_id=org and c.status='published' and c.access_scope='organization' and private.can_teach_course(c.id)),'[]') else '[]'::jsonb end,
 'pending',coalesce((select jsonb_agg(c.name) from private.qa24_requests r join public.cohorts c on c.id=r.group_id where r.learner=me),'[]'),
 'pool',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from public.learner_profiles lp where lp.status='active' and exists(select from public.learner_cohort_memberships lm where lm.learner_id=lp.id and lm.status='active' and private.qa24_teacher(lm.cohort_id))),'[]') else '[]'::jsonb end,
 'groups',coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.name,'pilot',q.pilot,'active',c.status='active',
 'courses',coalesce((select jsonb_agg(jsonb_build_object('id',cr.id,'name',cr.title) order by cr.title) from public.course_cohorts cc join public.courses cr on cr.id=cc.course_id where cc.cohort_id=c.id and cc.organization_id=org),'[]'),
 'code',case when staff then q.invite end,
 'requests',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from private.qa24_requests r join public.learner_profiles lp on lp.id=r.learner where r.group_id=c.id),'[]') else '[]'::jsonb end,
 'members',coalesce((select jsonb_agg(jsonb_build_object('name',lp.full_name,'id',lp.id) order by lp.full_name) from public.learner_cohort_memberships lm join public.learner_profiles lp on lp.id=lm.learner_id where lm.cohort_id=c.id and lm.status='active' and (staff or lp.id=me)),'[]'),
 'lessons',coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'title',s.title,'start',s.starts_at,'end',s.ends_at,'status',s.status,'task',x.task,
 'link',case when staff and s.status in ('scheduled','live','rescheduled') then x.room_url end,
 'hasLink',x.room_url is not null,
 'directAllowed',staff or adult,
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
 if title is null or length(title) not between 2 and 100 then raise exception 'Nom de classe invalide';end if;
 if not exists(select from public.courses c where c.id=course and c.organization_id=org and c.status='published' and c.access_scope='organization' and private.can_teach_course(c.id)) then raise exception 'Cours non attribué';end if;
 select id into strict person from public.profiles where auth_user_id=actor and organization_id=org and status='active';
 insert into public.cohorts(name,teacher_id,organization_id,status,is_public,enrollment_status,timezone)
 values(title,person,org,'active',false,'closed','Europe/Paris') returning id into g;
 insert into private.qa24_groups(id) values(g);
 insert into public.course_cohorts(organization_id,course_id,cohort_id,assigned_by) values(org,course,g,actor);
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
 if staff and op='attach_course' then
 if not exists(select from public.courses c where c.id=course and c.organization_id=org and c.status='published' and c.access_scope='organization' and private.can_teach_course(c.id)) then raise exception 'Cours non attribué';end if;
 insert into public.course_cohorts(organization_id,course_id,cohort_id,assigned_by) values(org,course,g,actor) on conflict do nothing;
 return '{}';
 end if;
 if op='join' then
 if not staff and not adult then raise exception 'Accès direct réservé aux adultes identifiés. Contactez le professeur.';end if;
 select x.room_url into link from public.live_sessions s join private.qa24_lessons x on x.id=s.id
 where s.id=sid and s.cohort_id=g and s.organization_id=org and s.status in ('scheduled','live','rescheduled')
 and now()>=s.starts_at-interval '15 minutes' and now()<s.ends_at;
 if link is null then raise exception 'Salle indisponible ou hors créneau';end if;
 return jsonb_build_object('link',link);
 end if;
 if staff and op in ('schedule','reschedule') then
 if dt is null or dt<now()-interval '15 minutes' or minutes is null or minutes not between 10 and 240 then raise exception 'Créneau invalide';end if;
 if link is not null and link !~ '^https://(meet[.]google[.]com|([a-z0-9-]+[.])?zoom[.]us|teams[.]microsoft[.]com)/[^[:space:]]+$' then raise exception 'Lien Meet, Zoom ou Teams requis';end if;
 perform pg_advisory_xact_lock(hashtext(actor::text));
 if op='schedule' then
 insert into public.live_sessions(organization_id,cohort_id,title,provider,join_url,host_user_id,starts_at,ends_at,timezone,status,created_by)
 values(org,g,title,case when link like 'https://meet.google.com/%' then 'google_meet' when link like '%zoom.us/%' then 'zoom' else 'other' end,null,actor,dt,dt+make_interval(mins=>minutes),'Europe/Paris','scheduled',actor) returning id into sid;
 insert into private.qa24_lessons(id,task,room_url) values(sid,nullif(trim(p->>'task'),''),link);
 else
 update public.live_sessions s set starts_at=dt,ends_at=dt+make_interval(mins=>minutes),status='rescheduled',join_url=null,change_reason='Modification du planning QA',
 provider=case when link like 'https://meet.google.com/%' then 'google_meet' when link like '%zoom.us/%' then 'zoom' else 'other' end
 where s.id=sid and s.cohort_id=g and s.host_user_id=actor and s.status in ('scheduled','rescheduled') and exists(select from private.qa24_lessons x where x.id=sid);
 if not found then raise exception 'Report indisponible';end if;
 update private.qa24_lessons set room_url=link where id=sid;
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
 if not exists(select from public.learner_cohort_memberships lm where lm.cohort_id=g and lm.learner_id=l and lm.status='active') then raise exception 'Élève non inscrit';end if;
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

-- Rattachement de la fixture de récitation uniquement. Les autres classes
-- existantes sans cours sont associées explicitement depuis l’interface.
insert into public.course_cohorts(organization_id,course_id,cohort_id,assigned_by)
select c.organization_id,cr.id,c.id,p.auth_user_id
from private.qa24_groups q join public.cohorts c on c.id=q.id
join public.courses cr on cr.organization_id=c.organization_id
join public.profiles p on p.id=c.teacher_id
where not q.pilot and c.name='Atelier audio · QA'
and cr.title='Hidayat al-Mustafid fi Ahkam at-Tajwid'
and cr.status='published' and cr.access_scope='organization'
and not exists(select from public.course_cohorts cc where cc.cohort_id=c.id)
on conflict do nothing;
