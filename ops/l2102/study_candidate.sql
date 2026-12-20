-- L2.10.2 candidate only; apply after independent backup and full release review.
-- No data from QA. Existing production progress and notes remain canonical.
do $$begin
 if not exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f') then raise exception 'Organisation cible absente'; end if;
 if to_regclass('private.kv3_study') is not null then raise exception 'Objet déjà présent'; end if;
end$$;
create table private.kv3_study (
 profile_id uuid not null references public.profiles(id) on delete cascade,
 session_id uuid not null references public.sessions(id) on delete cascade,
 resource_id uuid references public.lesson_resources(id) on delete set null,
 seconds integer not null default 0 check(seconds between 0 and 86400),
 viewed timestamptz not null default now(),
 attempts integer not null default 0 check(attempts>=0),
 correct boolean,
 primary key(profile_id,session_id)
);
alter table private.kv3_study enable row level security;
revoke all on private.kv3_study from public,anon,authenticated;
create function private.kv3_free_resource(resource uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.lesson_resources r
 join public.sessions s on s.id=r.session_id and s.lesson_id=r.lesson_id and s.organization_id=r.organization_id
 join public.lessons l on l.id=s.lesson_id and l.organization_id=r.organization_id
 join public.chapters c on c.id=l.chapter_id and c.organization_id=r.organization_id
 join public.books b on b.id=c.book_id and b.organization_id=r.organization_id
 join public.subjects d on d.id=b.subject_id and d.organization_id=r.organization_id
 where r.id=resource and r.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
 and r.status='active' and r.distribution_authorized and r.published_at<=now() and r.correction_activity_id is null
 and r.access_tier='free' and s.access_tier='free' and s.status='published' and s.published_at<=now()
 and l.status='published' and c.status='published' and b.status='published' and d.status='published')
$$;
revoke all on function private.kv3_free_resource(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_study_v3(p_profile uuid, p_action text DEFAULT 'list'::text, p_session uuid DEFAULT NULL::uuid, p_resource uuid DEFAULT NULL::uuid, p_seconds integer DEFAULT NULL::integer, p_body text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 teacher uuid; learner uuid; topic text; thread uuid; label text; result jsonb;
begin
 if auth.uid() is null or not coalesce(private.can_act_as_profile(p_profile),false)
 or not exists(select from public.profiles where id=p_profile and status='active' and organization_id=org)
 or not exists(select from public.organization_memberships where user_id=auth.uid() and organization_id=org and status='active' and role in ('learner','parent'))
 then raise exception 'Profil inaccessible'; end if;
 if p_action='list' then
 return coalesce((select jsonb_agg(to_jsonb(x) order by x.viewed desc) from private.kv3_study x
 join public.sessions s on s.id=x.session_id where x.profile_id=p_profile and s.status='published' and s.access_tier='free' and s.organization_id=org and exists(select from public.lesson_resources r where r.session_id=s.id and private.kv3_free_resource(r.id))),'[]');
 end if;
 select s.title into strict label from public.sessions s where s.id=p_session and s.organization_id=org
 and s.status='published' and s.access_tier='free'
 and exists(select from public.lesson_resources r where r.session_id=s.id and r.access_tier='free' and r.correction_activity_id is null and private.kv3_free_resource(r.id));
 if p_action='position' then
 if p_seconds is null or p_seconds not between 0 and 86400 then raise exception 'Position invalide' using errcode='22023';end if;
 if not exists(select from public.lesson_resources r where r.session_id=p_session and r.id=p_resource and r.resource_type='youtube' and r.correction_activity_id is null and private.kv3_free_resource(r.id)) then raise exception 'Vidéo inaccessible'; end if;
 insert into private.kv3_study(profile_id,session_id,resource_id,seconds) values(p_profile,p_session,p_resource,p_seconds)
 on conflict(profile_id,session_id) do update set seconds=excluded.seconds,resource_id=excluded.resource_id,viewed=now();
 elsif p_action='open' then
 insert into private.kv3_study(profile_id,session_id) values(p_profile,p_session)
 on conflict(profile_id,session_id) do update set viewed=now();
 elsif p_action='exercise' and p_body in ('yes','no') then
 -- Autocorrection indicative, sans aucun effet sur la validation.
 insert into private.kv3_study(profile_id,session_id,attempts,correct) values(p_profile,p_session,1,p_body='yes')
 on conflict(profile_id,session_id) do update set attempts=private.kv3_study.attempts+1,correct=excluded.correct,viewed=now();
 elsif p_action in ('ask','messages') then
 select lp.id,tp.auth_user_id into learner,teacher from public.learner_profiles lp
 join public.learner_cohort_memberships lm on lm.learner_id=lp.id and lm.profile_id=lp.profile_id and lm.status='active'
 join public.cohorts c on c.id=lm.cohort_id and c.status='active' and c.organization_id=org
 join public.profiles tp on tp.id=c.teacher_id and tp.status='active'
 join public.organization_memberships om on om.user_id=tp.auth_user_id and om.organization_id=org and om.role='teacher' and om.status='active'
 join public.sessions s on s.id=p_session join public.lessons l on l.id=s.lesson_id
 join public.chapters ch on ch.id=l.chapter_id join public.books b on b.id=ch.book_id
 where lp.organization_id=org and lp.profile_id=p_profile and lp.status='active' and lm.organization_id=org and tp.organization_id=org
 and (lp.user_id=auth.uid() or lp.guardian_user_id=auth.uid())
 and (c.subject_id is null or c.subject_id=b.subject_id)
 and exists(select from public.course_cohorts cc where cc.cohort_id=c.id and cc.course_id=l.course_id and cc.organization_id=org)
 and private.is_teacher_for_learner(tp.auth_user_id,lp.id)
 order by c.subject_id nulls last,c.id limit 1;
 if teacher is null then
 if p_action='ask' then raise exception 'Professeur non affecté';end if;
 return jsonb_build_object('available',false,'items','[]'::jsonb);
 end if;
 topic:=left(label,112)||' ['||p_session::text||']';
 perform pg_advisory_xact_lock(hashtext(learner::text),hashtext(topic));
 select id into thread from public.pedagogical_conversations where organization_id=org and learner_id=learner and teacher_user_id=teacher and subject=topic and status='open' order by created_at desc limit 1;
 if p_action='ask' then
 if coalesce(char_length(btrim(p_body)),0) not between 1 and 2000 then raise exception 'Question invalide' using errcode='22023';end if;
 if thread is null then
 insert into public.pedagogical_conversations(organization_id,learner_id,teacher_user_id,created_by,subject,status) values(org,learner,teacher,auth.uid(),topic,'open') returning id into thread;
 end if;
 insert into public.pedagogical_messages(organization_id,conversation_id,sender_user_id,body) values(org,thread,auth.uid(),btrim(p_body));
 update public.pedagogical_conversations set last_message_at=now() where id=thread;
 end if;
 select jsonb_agg(jsonb_build_object('id',m.id,'body',m.body,'author',case when m.sender_user_id=teacher then 'Professeur' when m.sender_user_id=auth.uid() then 'Moi' else 'Famille' end) order by m.created_at)
 into result from public.pedagogical_messages m join public.pedagogical_conversations c on c.id=m.conversation_id
 where c.organization_id=org and c.learner_id=learner and c.teacher_user_id=teacher and c.subject=topic and private.can_access_pedagogical_conversation(c.id);
 return jsonb_build_object('available',true,'items',coalesce(result,'[]'));
 else raise exception 'Action invalide';end if;
 return '{}'::jsonb;
end$function$;
revoke all on function private.kv3_study_v3(uuid,text,uuid,uuid,integer,text) from public,anon,authenticated;
grant execute on function private.kv3_study_v3(uuid,text,uuid,uuid,integer,text) to authenticated;
create or replace function public.qa_study_v3(p_profile uuid,p_action text default 'list',p_session uuid default null,p_resource uuid default null,p_seconds integer default null,p_body text default null)
returns jsonb language sql security invoker set search_path='' as $$
 select private.kv3_study_v3(p_profile,p_action,p_session,p_resource,p_seconds,p_body)
$$;
revoke all on function public.qa_study_v3(uuid,text,uuid,uuid,integer,text) from public,anon,authenticated;
grant execute on function public.qa_study_v3(uuid,text,uuid,uuid,integer,text) to authenticated;
