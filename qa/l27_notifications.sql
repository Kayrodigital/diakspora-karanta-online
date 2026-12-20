-- L2.7 — Centre de notifications calculé à la demande. QA exclusivement.
do $$begin
 if (select count(*) from private.qa24_groups g join public.cohorts c on c.id=g.id where g.pilot and c.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee')<>1
 or to_regclass('private.qa26_review_state') is null then raise exception 'QA Karanta requise';end if;
end$$;

create table private.qa27_preferences (
 organization_id uuid not null references public.organizations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 revision boolean not null default true,
 live boolean not null default true,
 homework boolean not null default true,
 parent boolean not null default true,
 lead_minutes integer not null default 60 check(lead_minutes in(15,60,1440)),
 updated_at timestamptz not null default now(),
 primary key(organization_id,user_id)
);
create table private.qa27_reads (
 organization_id uuid not null references public.organizations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 event_id text not null check(event_id ~ '^[0-9a-f]{32}$'),
 read_at timestamptz not null default now(),
 primary key(organization_id,user_id,event_id)
);
alter table private.qa27_preferences enable row level security;
alter table private.qa27_reads enable row level security;
revoke all on private.qa27_preferences,private.qa27_reads from public,anon,authenticated;

-- Exécuté uniquement par le RPC de confiance, avec le JWT de l'acteur.
-- Les clés ne contiennent ni données privées ni URL de salle / stockage.
create function private.qa27_events(org uuid,prefs jsonb)
returns table(id text,kind text,title text,body text,subject text,profile uuid,target text,is_child boolean,when_at timestamptz,event_at timestamptz)
language sql stable set search_path='' as $$
 with
 own as materialized (
  select p.id from public.profiles p where p.organization_id=org and p.auth_user_id=auth.uid() and p.status='active'
 ),
 family as materialized (
  select p.id,coalesce(nullif(p.preferred_name,''),p.full_name) as display_name,
   not exists(select from own o where o.id=p.id) as child
  from public.profiles p
  where p.organization_id=org and p.status='active' and private.qa26_profile(p.id,org)
   and (exists(select from own o where o.id=p.id)
     or (exists(select from public.organization_memberships m where m.organization_id=org and m.user_id=auth.uid() and m.status='active' and m.role='parent')
       and exists(select from public.family_relationships r join own o on o.id=r.parent_profile_id
        where r.organization_id=org and r.child_profile_id=p.id and r.status='active')))
 ),
 family_classes as materialized (
  select f.id as pid,f.child,f.display_name,l.id as learner,c.id as cohort
  from family f join public.learner_profiles l on l.profile_id=f.id and l.organization_id=org
  join public.learner_cohort_memberships lm on lm.learner_id=l.id and lm.profile_id=f.id and lm.organization_id=org and lm.status='active'
  join public.cohorts c on c.id=lm.cohort_id and c.organization_id=org and c.status='active'
  join private.qa24_groups g on g.id=c.id
  where l.status='active' and private.qa24_family(l.id)
 ),
 teacher_classes as materialized (
  select c.id from public.cohorts c join private.qa24_groups g on g.id=c.id
  where c.organization_id=org and c.status='active' and private.qa24_teacher(c.id)
 ),
 teacher_learners as materialized (
  select c.id as cohort,l.id as learner,coalesce(nullif(l.preferred_name,''),pr.preferred_name,l.full_name) as display_name
  from teacher_classes c join public.learner_cohort_memberships lm on lm.cohort_id=c.id and lm.organization_id=org and lm.status='active'
  join public.learner_profiles l on l.id=lm.learner_id and l.profile_id=lm.profile_id and l.organization_id=org and l.status='active'
  join public.profiles pr on pr.id=l.profile_id and pr.organization_id=org and pr.status='active'
 ),
 scope as (
  select f.cohort,f.pid,f.child,case when f.child then f.display_name end as subject from family_classes f
  union
  select t.id,null::uuid,false,null::text from teacher_classes t
 ),
 meetings as materialized (
  select m.id,m.title,m.starts_at,m.ends_at,m.status,m.updated_at,x.task,m.cohort_id
  from public.live_sessions m join private.qa24_lessons x on x.id=m.id
  where m.organization_id=org and exists(select from scope s where s.cohort=m.cohort_id)
 ),
 due as (
  select f.id,f.child,f.display_name,count(*) as n,max(r.next_due) as due_at,
   md5(string_agg(r.concept||':'||extract(epoch from r.next_due)::text,'|' order by r.concept)) as version
  from family f join private.qa26_review_state r on r.profile_id=f.id
  join public.quiz_questions qq on qq.id=r.question_id join public.quizzes q on q.id=qq.quiz_id and q.organization_id=org
  where (prefs->>'revision')::boolean and r.next_due<=now() and private.qa26_available(q.id)
  group by f.id,f.child,f.display_name
 )
 select md5('review:'||d.id||':'||d.version),'review','Révisions à faire',
  case when d.n=1 then 'Une notion à réviser.' else d.n||' notions à réviser.' end,
  case when d.child then d.display_name end,d.id,'review',d.child,d.due_at,d.due_at
 from due d
 union all
 select md5('live:'||m.id||':'||coalesce(s.pid::text,'teacher')||':'||extract(epoch from m.starts_at)||':'||extract(epoch from m.ends_at)),
  'live',case when m.starts_at<=now() then 'Cours en cours' else 'Cours à venir' end,m.title,s.subject,s.pid,'class',s.child,
  m.starts_at,m.starts_at-make_interval(mins=>(prefs->>'lead_minutes')::int)
 from meetings m join scope s on s.cohort=m.cohort_id
 where (prefs->>'live')::boolean and m.status in('scheduled','live','rescheduled')
  and m.ends_at>now() and m.starts_at<=now()+make_interval(mins=>(prefs->>'lead_minutes')::int)
 union all
 select md5('cancel:'||m.id||':'||coalesce(s.pid::text,'teacher')||':'||extract(epoch from m.updated_at)),
  'live','Cours annulé',m.title,s.subject,s.pid,'class',s.child,m.starts_at,m.updated_at
 from meetings m join scope s on s.cohort=m.cohort_id
 where (prefs->>'live')::boolean and m.status='cancelled' and m.updated_at>=now()-interval '7 days'
 union all
 select md5('correction:'||v.id||':'||f.pid||':'||extract(epoch from v.corrected_at)),
  'correction','Correction audio disponible',m.title,case when f.child then f.display_name end,f.pid,'class',f.child,v.corrected_at,v.corrected_at
 from family_classes f join meetings m on m.cohort_id=f.cohort join private.qa24_voice v on v.lesson=m.id and v.learner=f.learner
 where (prefs->>'homework')::boolean and m.status<>'cancelled' and v.correction is not null and v.corrected_at>=now()-interval '30 days'
  and private.qa24_audio(v.correction,false)
  and exists(select from storage.objects o where o.bucket_id='homework' and o.name=v.correction)
 union all
 select md5('homework:'||v.id),'homework','Devoir audio à corriger',m.title,t.display_name,null::uuid,'class',false,v.sent_at,v.sent_at
 from teacher_learners t join meetings m on m.cohort_id=t.cohort join private.qa24_voice v on v.lesson=m.id and v.learner=t.learner
 where (prefs->>'homework')::boolean and m.status<>'cancelled' and v.correction is null and v.sent_at>=now()-interval '30 days'
  and private.qa24_audio(v.path,false)
  and exists(select from storage.objects o where o.bucket_id='homework' and o.name=v.path)
 union all
 select md5('attendance:'||a.id||':'||a.status||':'||extract(epoch from a.recorded_at)),
  'attendance',case a.status when 'late' then 'Retard signalé' else 'Absence non excusée' end,m.title,f.display_name,f.pid,'class',true,m.starts_at,a.recorded_at
 from family_classes f join meetings m on m.cohort_id=f.cohort join public.session_attendance a on a.live_session_id=m.id and a.learner_id=f.learner and a.organization_id=org
 where (prefs->>'parent')::boolean and f.child and m.status<>'cancelled' and a.status in ('late','unexcused_absence') and a.recorded_at>=now()-interval '7 days'
 union all
 select md5('validation:'||p.id||':'||extract(epoch from p.validated_at)),
  'validation','Séance validée par le professeur',s.title,f.display_name,f.id,'progress',true,p.validated_at,p.validated_at
 from family f join public.profile_session_progress p on p.profile_id=f.id and p.organization_id=org
 join public.sessions s on s.id=p.session_id and s.organization_id=org
 where (prefs->>'parent')::boolean and f.child and p.status='validated' and p.validated_at>=now()-interval '30 days'
  and s.status='published' and s.published_at<=now()
  and (private.can_profile_access_lesson(f.id,s.lesson_id)
   or (s.access_tier='free' and exists(select from public.lesson_resources r where r.session_id=s.id and private.qa_can_read_resource(r.id) and r.access_tier='free' and r.correction_activity_id is null)))
$$;
revoke all on function private.qa27_events(uuid,jsonb) from public,anon,authenticated;

-- Les mutations ne portent que sur la boîte de l'acteur et sur les événements
-- encore accessibles. Pas de fan-out, de destinataire fourni ni d'envoi externe.
create function private.qa27_rpc(p_action text,p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 actor uuid:=auth.uid();
 own uuid; family_role boolean; parent_role boolean; teacher_role boolean;
 pref jsonb; eid text; unread_count integer; total_count integer; items jsonb;
begin
 if actor is null then raise exception 'Connexion requise' using errcode='42501';end if;
 select p.id into own from public.profiles p where p.organization_id=org and p.auth_user_id=actor and p.status='active' order by p.created_at,p.id limit 1;
 select exists(select from public.organization_memberships m where m.organization_id=org and m.user_id=actor and m.status='active' and m.role in('learner','parent')),
 exists(select from public.organization_memberships m where m.organization_id=org and m.user_id=actor and m.status='active' and m.role='parent')
 into family_role,parent_role;
 teacher_role:=coalesce((private.qa23_member()).kind='teacher',false);
 if own is null or not(family_role or teacher_role) or not exists(select from private.qa24_groups g join public.cohorts c on c.id=g.id where g.pilot and c.organization_id=org) then
 raise exception 'Notifications non disponibles pour ce compte' using errcode='42501';end if;
 if jsonb_typeof(p_payload) is distinct from 'object' then raise exception 'Paramètres invalides' using errcode='22023';end if;
 select jsonb_build_object('revision',x.revision,'live',x.live,'homework',x.homework,'parent',x.parent,'lead_minutes',x.lead_minutes) into pref
 from private.qa27_preferences x where x.organization_id=org and x.user_id=actor;
 pref:=coalesce(pref,'{"revision":true,"live":true,"homework":true,"parent":true,"lead_minutes":60}'::jsonb);
 if p_action='settings' then
  if p_payload-array['revision','live','homework','parent','lead_minutes']<>'{}'::jsonb
  or exists(select from unnest(array['revision','live','homework','parent']) k where jsonb_typeof(p_payload->k) is distinct from 'boolean')
  or jsonb_typeof(p_payload->'lead_minutes') is distinct from 'number'
  or coalesce(p_payload->>'lead_minutes','') not in('15','60','1440') then
   raise exception 'Préférences invalides' using errcode='22023';end if;
  insert into private.qa27_preferences(organization_id,user_id,revision,live,homework,parent,lead_minutes)
  values(org,actor,(p_payload->>'revision')::boolean,(p_payload->>'live')::boolean,(p_payload->>'homework')::boolean,(p_payload->>'parent')::boolean,(p_payload->>'lead_minutes')::int)
  on conflict(organization_id,user_id) do update set revision=excluded.revision,live=excluded.live,homework=excluded.homework,parent=excluded.parent,lead_minutes=excluded.lead_minutes,updated_at=now();
  pref:=p_payload;
 elsif p_action in('read','unread') then
  eid:=p_payload->>'id';
  if eid is null or eid !~ '^[0-9a-f]{32}$' or p_payload-'id'<>'{}'::jsonb or not exists(select from private.qa27_events(org,pref) e where e.id=eid) then
   raise exception 'Notification inaccessible' using errcode='42501';end if;
  if p_action='read' then
   insert into private.qa27_reads(organization_id,user_id,event_id) values(org,actor,eid) on conflict do nothing;
  else
   delete from private.qa27_reads r where r.organization_id=org and r.user_id=actor and r.event_id=eid;
  end if;
 elsif p_action='read_all' then
  if p_payload<>'{}'::jsonb then raise exception 'Paramètres invalides' using errcode='22023';end if;
  insert into private.qa27_reads(organization_id,user_id,event_id)
  select org,actor,e.id from private.qa27_events(org,pref) e on conflict do nothing;
 elsif p_action is distinct from 'list' or p_payload<>'{}'::jsonb then raise exception 'Action invalide' using errcode='22023';
 end if;
 with events as materialized (
  select e.*,r.read_at from private.qa27_events(org,pref) e
  left join private.qa27_reads r on r.organization_id=org and r.user_id=actor and r.event_id=e.id
 ), recent as (
  select * from events order by (read_at is null) desc,event_at desc,id limit 100
 )
 select (select count(*) from events where read_at is null),(select count(*) from events),
  coalesce((select jsonb_agg(to_jsonb(recent) order by (read_at is null) desc,event_at desc,id) from recent),'[]'::jsonb)
 into unread_count,total_count,items;
 return jsonb_build_object('owner_profile',own,'family',family_role,'parent',parent_role,'teacher',teacher_role,'preferences',pref,
  'unread',unread_count,'total',total_count,'items',items);
end$$;
revoke all on function private.qa27_rpc(text,jsonb) from public,anon,authenticated;
grant execute on function private.qa27_rpc(text,jsonb) to authenticated;
create function public.qa27_center(p_action text default 'list',p_payload jsonb default '{}')
returns jsonb language sql security invoker set search_path='' as $$
 select private.qa27_rpc(p_action,p_payload)
$$;
revoke all on function public.qa27_center(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa27_center(text,jsonb) to authenticated;
