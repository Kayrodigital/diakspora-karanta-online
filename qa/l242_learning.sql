-- L2.4.2 : habilitations pédagogiques pour les classes V3 attribuées.
do $$begin if not exists(select from private.qa24_groups q where q.pilot) then raise exception 'QA uniquement';end if;end$$;
create function private.qa242_class_scope(p_profile uuid,p_course uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.learner_cohort_memberships lm join public.cohorts c on c.id=lm.cohort_id
 join public.course_cohorts cc on cc.cohort_id=c.id and cc.organization_id=c.organization_id
 where lm.profile_id=p_profile and lm.status='active' and c.status='active'
 and cc.course_id=p_course and lm.organization_id=c.organization_id and private.qa24_teacher(c.id))
$$;
revoke all on function private.qa242_class_scope(uuid,uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION public.qa_team_v3(op text DEFAULT 'list'::text, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m private.qa23_staff:=private.qa23_member();w private.qa23_books;
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 i integer;j integer;item jsonb;f jsonb;thread uuid;questions jsonb:='[]';checks jsonb:='[]';msg text:=trim(payload->>'body');v integer;
begin
 if m.actor is null then raise exception 'Équipe non habilitée';end if;
 if op='list' then
 if m.kind='teacher' then
 select coalesce(jsonb_agg(jsonb_build_object('id',p.id,'name',pr.full_name,'title',s.title,'version',s.version,'date',p.completed_at) order by p.completed_at),'[]') into checks
 from public.profile_session_progress p join public.sessions s on s.id=p.session_id
 join public.profiles pr on pr.id=p.profile_id
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where p.organization_id=org and p.status='completed' and s.requires_validation and s.status='published'
 and private.qa242_class_scope(p.profile_id,l.course_id) and private.can_validate_profile_session(p.profile_id,s.id);
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'title',s.title,'name',lp.full_name,'items',
 (select jsonb_agg(jsonb_build_object('body',ms.body,'staff',ms.sender_user_id=c.teacher_user_id) order by ms.created_at) from public.pedagogical_messages ms where ms.conversation_id=c.id)) order by c.last_message_at desc),'[]') into questions
 from public.pedagogical_conversations c join public.learner_profiles lp on lp.id=c.learner_id
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.status='open' and c.organization_id=org and c.teacher_user_id=m.actor and private.qa242_class_scope(lp.profile_id,l.course_id);
 end if;
 return jsonb_build_object('actor',m.actor,'role',m.kind,'publisher',m.publisher,'questions',questions,'checks',checks,
 'subjects',(select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name) order by s.name) from public.subjects s where s.organization_id=org and s.status='published'),
 'books',coalesce((select jsonb_agg(to_jsonb(b) order by b.title) from private.qa23_books b where private.qa23_access(b.id::text)),'[]'));
 end if;
 if op='validate' and m.kind='teacher' then
 update public.profile_session_progress p set status='validated' from public.sessions s, public.lessons l,public.chapters ch
 where p.id=(payload->>'id')::uuid and p.organization_id=org and p.session_id=s.id and s.lesson_id=l.id and l.chapter_id=ch.id
 and p.status='completed' and s.requires_validation and s.status='published' and s.version=(payload->>'version')::integer
 and private.qa242_class_scope(p.profile_id,l.course_id) and private.can_validate_profile_session(p.profile_id,s.id);
 if not found then raise exception 'Validation indisponible'; end if;return '{}';
 elsif op='reply' and m.kind='teacher' then
 select c.id into thread from public.pedagogical_conversations c
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.id=(payload->>'id')::uuid and c.status='open' and c.organization_id=org and c.teacher_user_id=m.actor
 and exists(select from public.learner_profiles lp where lp.id=c.learner_id and private.qa242_class_scope(lp.profile_id,l.course_id)) for update of c;
 if thread is null then raise exception 'Conversation indisponible';end if;
 insert into public.pedagogical_messages(organization_id,conversation_id,sender_user_id,body) values(org,thread,m.actor,msg);
 return '{}';
 elsif op='create' and m.kind='teacher' then
 insert into private.qa23_books(id,cohort,subject,title)
 select gen_random_uuid(),m.cohort,s.id,trim(payload->>'title') from public.subjects s where s.id=(payload->>'subject')::uuid and s.organization_id=org and s.status='published' returning * into strict w;
 insert into private.qa23_scope select a.actor,w.id from private.qa23_staff a where a.cohort=m.cohort and a.active and (a.actor=m.actor or (a.kind='assistant' and payload->>'share'='true'));
 else
 if not private.qa23_access(payload->>'book') then raise exception 'Livre non attribué'; end if;
 select * into strict w from private.qa23_books b where b.id=(payload->>'book')::uuid for update;
 if w.rev is distinct from (payload->>'rev')::integer or w.stage is distinct from payload->>'stage' then raise exception 'Version modifiée. Actualisez le tableau.'; end if;
 if op in ('add','move','attach','detach','edit') then
 if w.stage='review' then raise exception 'Relecture en cours';end if;
 i:=(payload->>'index')::integer;
 if op<>'add' and (i is null or i<0 or i>=jsonb_array_length(w.items)) then raise exception 'Séance inconnue'; end if;
 item:=w.items->i;
 if op in ('add','edit') then
 if coalesce(length(trim(payload->>'title')),0) not between 2 and 180 or coalesce(length(trim(payload->>'chapter')),0) not between 2 and 150 or length(payload->>'summary')>10000 then raise exception 'Titre ou chapitre incomplet';end if;
 if op='add' then
 item:=jsonb_build_object('id',gen_random_uuid(),'chapter',trim(payload->>'chapter'),'title',trim(payload->>'title'),'summary',coalesce(payload->>'summary',''),'files','[]'::jsonb);
 select coalesce(max(ord),jsonb_array_length(w.items)) into v from jsonb_array_elements(w.items) with ordinality x(el,ord) where el->>'chapter'=item->>'chapter';
 w.items:=jsonb_insert(w.items,array[v::text],item);
 else
 if exists(select from public.sessions where id=(item->>'id')::uuid) then raise exception 'Séance déjà publiée';end if;
 w.items:=jsonb_set(w.items,array[i::text],item||jsonb_build_object('title',trim(payload->>'title'),'summary',coalesce(payload->>'summary','')));
 end if;
 elsif op='move' then
 j:=i+(payload->>'direction')::int;
 if j is null or j<0 or abs(i-j)<>1 or w.items->j->>'chapter' is distinct from item->>'chapter' then raise exception 'Déplacement hors chapitre'; end if;
 w.items:=jsonb_set(jsonb_set(w.items,array[i::text],w.items->j),array[j::text],item);
 elsif op='attach' then
 f:=payload->'file';
 if not exists(select from storage.objects where bucket_id='course-media' and name=f->>'path' and name like 'qa23/'||w.id::text||'/'||m.actor::text||'/%')
 or coalesce(length(trim(f->>'title')),0) not between 2 and 180 then raise exception 'Dépôt non vérifié';end if;
 w.items:=jsonb_set(w.items,array[i::text,'files'],(item->'files')||jsonb_build_array(f));
 elsif op='detach' then
 j:=(payload->>'fileIndex')::integer;
 if j is null or j<0 or j>=jsonb_array_length(item->'files') or exists(select from public.lesson_resources r where r.storage_path=item->'files'->j->>'path') then raise exception 'Retrait impossible'; end if;
 w.items:=w.items #- array[i::text,'files',j::text];
 end if;
 w.rev:=w.rev+1;w.stage:='draft';w.reason:=null;
 elsif op='submit' and w.stage='draft' then perform private.qa23_check(w);w.stage:='review';
 elsif op='return' and w.stage='review' and m.kind='teacher' and length(msg) between 2 and 1000 then w.stage:='changes';w.reason:=msg;
 elsif op='approve' and w.stage='review' and m.kind='teacher' then perform private.qa23_check(w);w.stage:='approved';
 elsif op='publish' and w.stage='approved' and m.kind='teacher' and m.publisher and payload->>'rights'='true' and payload->>'confirm'='true' then
 perform private.qa23_publish(w);w.live:=w.rev;w.stage:='published';
 else raise exception 'Action non autorisée ou étape incomplète';end if;
 update private.qa23_books set items=w.items,stage=w.stage,rev=w.rev,reason=w.reason,live=w.live where id=w.id;
 end if;
 insert into private.qa23_log(book,rev,stage,actor,snapshot,note) values(w.id,w.rev,w.stage,m.actor,w.items,case when w.stage='published' then 'Droits de diffusion gratuite QA confirmés' else w.reason end);
 return jsonb_build_object('id',w.id,'rev',w.rev,'stage',w.stage);
end$function$;
CREATE OR REPLACE FUNCTION public.qa_study_v3(p_profile uuid, p_action text DEFAULT 'list'::text, p_session uuid DEFAULT NULL::uuid, p_resource uuid DEFAULT NULL::uuid, p_seconds integer DEFAULT NULL::integer, p_body text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 teacher uuid; learner uuid; topic text; thread uuid; label text; result jsonb;
begin
 if auth.uid() is null or not coalesce(private.can_act_as_profile(p_profile),false)
 or not exists(select from public.profiles where id=p_profile and status='active' and organization_id=org)
 or not exists(select from public.organization_memberships where user_id=auth.uid() and organization_id=org and status='active' and role in ('learner','parent'))
 then raise exception 'Profil inaccessible'; end if;
 if p_action='list' then
 return coalesce((select jsonb_agg(to_jsonb(x) order by x.viewed desc) from private.qa_study x
 join public.sessions s on s.id=x.session_id where x.profile_id=p_profile and s.status='published' and s.access_tier='free' and s.organization_id=org),'[]');
 end if;
 select s.title into strict label from public.sessions s where s.id=p_session and s.organization_id=org
 and s.status='published' and s.access_tier='free'
 and exists(select from public.lesson_resources r where r.session_id=s.id and r.access_tier='free' and r.correction_activity_id is null and private.qa_can_read_resource(r.id));
 if p_action='position' then
 if not exists(select from public.lesson_resources r where r.session_id=p_session and r.id=p_resource and r.resource_type='youtube' and r.correction_activity_id is null and private.qa_can_read_resource(r.id)) then raise exception 'Vidéo inaccessible'; end if;
 insert into private.qa_study(profile_id,session_id,resource_id,seconds) values(p_profile,p_session,p_resource,p_seconds)
 on conflict(profile_id,session_id) do update set seconds=excluded.seconds,resource_id=excluded.resource_id,viewed=now();
 elsif p_action='open' then
 insert into private.qa_study(profile_id,session_id) values(p_profile,p_session)
 on conflict(profile_id,session_id) do update set viewed=now();
 elsif p_action='exercise' and p_body in ('yes','no') then
 -- Autocorrection indicative, sans aucun effet sur la validation.
 insert into private.qa_study(profile_id,session_id,attempts,correct) values(p_profile,p_session,1,p_body='yes')
 on conflict(profile_id,session_id) do update set attempts=private.qa_study.attempts+1,correct=excluded.correct,viewed=now();
 elsif p_action in ('ask','messages') then
 select lp.id,tp.auth_user_id into learner,teacher from public.learner_profiles lp
 join public.learner_cohort_memberships lm on lm.learner_id=lp.id and lm.profile_id=lp.profile_id and lm.status='active'
 join public.cohorts c on c.id=lm.cohort_id and c.status='active' and c.organization_id=org
 join public.profiles tp on tp.id=c.teacher_id and tp.status='active'
 join public.organization_memberships om on om.user_id=tp.auth_user_id and om.organization_id=org and om.role='teacher' and om.status='active'
 join public.sessions s on s.id=p_session join public.lessons l on l.id=s.lesson_id
 join public.chapters ch on ch.id=l.chapter_id join public.books b on b.id=ch.book_id
 where lp.organization_id=org and lp.profile_id=p_profile and lp.status='active'
 and (lp.user_id=auth.uid() or lp.guardian_user_id=auth.uid())
 and (c.subject_id is null or c.subject_id=b.subject_id)
 and (not exists(select from private.qa24_groups q where q.id=c.id) or exists(select from public.course_cohorts cc where cc.cohort_id=c.id and cc.course_id=l.course_id and cc.organization_id=org))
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
 if thread is null then
 insert into public.pedagogical_conversations(organization_id,learner_id,teacher_user_id,created_by,subject,status) values(org,learner,teacher,auth.uid(),topic,'open') returning id into thread;
 end if;
 insert into public.pedagogical_messages(organization_id,conversation_id,sender_user_id,body) values(org,thread,auth.uid(),btrim(p_body));
 update public.pedagogical_conversations set last_message_at=now() where id=thread;
 end if;
 select jsonb_agg(jsonb_build_object('id',m.id,'body',m.body,'author',case when m.sender_user_id=teacher or exists(select from private.qa23_staff staff where staff.actor=m.sender_user_id and staff.kind='teacher') then 'Professeur' when m.sender_user_id=auth.uid() then 'Moi' else 'Famille' end) order by m.created_at)
 into result from public.pedagogical_messages m join public.pedagogical_conversations c on c.id=m.conversation_id
 where c.organization_id=org and c.learner_id=learner and c.teacher_user_id=teacher and c.subject=topic and private.can_access_pedagogical_conversation(c.id);
 return jsonb_build_object('available',true,'items',coalesce(result,'[]'));
 else raise exception 'Action invalide';end if;
 return '{}'::jsonb;
end$function$;
revoke all on function public.qa_team_v3(text,jsonb), public.qa_study_v3(uuid,text,uuid,uuid,integer,text) from public,anon;
grant execute on function public.qa_team_v3(text,jsonb), public.qa_study_v3(uuid,text,uuid,uuid,integer,text) to authenticated;

