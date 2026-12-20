-- Base de recette uniquement. Aucun déploiement automatique.
do $$begin
 if not exists(select from public.cohorts where id='2e887777-dd60-4d09-b116-47720856fe51' and name='Recette V3 • Famille pilote') then raise exception 'QA uniquement'; end if;
end$$;
create table private.qa23_staff(
 actor uuid primary key references auth.users on delete cascade,
 cohort uuid not null references public.cohorts on delete cascade,
 kind text not null check(kind in ('assistant','teacher')),
 publisher boolean not null default false, active boolean not null default true,
 check(not publisher or kind='teacher'));
create table private.qa23_books(
 id uuid primary key, cohort uuid not null references public.cohorts,
 subject uuid not null references public.subjects,title text not null check(length(btrim(title)) between 2 and 145),
 items jsonb not null default '[]', rev integer not null default 1,
 stage text not null default 'draft' check(stage in ('draft','review','changes','approved','published')),
 reason text,live integer not null default 0);
create table private.qa23_scope(
 actor uuid references private.qa23_staff on delete cascade,
 book uuid references private.qa23_books on delete cascade,primary key(actor,book));
create table private.qa23_log(
 book uuid references private.qa23_books on delete cascade,rev integer,stage text,actor uuid,
 snapshot jsonb,note text,at timestamptz not null default clock_timestamp(), primary key(book,rev,stage));
alter table private.qa23_staff enable row level security;
alter table private.qa23_books enable row level security;
alter table private.qa23_scope enable row level security;
alter table private.qa23_log enable row level security;
revoke all on private.qa23_staff,private.qa23_books,private.qa23_scope,private.qa23_log from public,anon,authenticated;

insert into private.qa23_books(id,cohort,subject,title,items,stage,live)
select b.id,cc.cohort_id,b.subject_id,b.title,
jsonb_agg(jsonb_build_object('id',s.id,'chapter',ch.title,'title',s.title,'summary',coalesce(s.summary,''),'files','[]'::jsonb) order by ch.order_index,l.order_index,s.order_index),
'published',1
from public.course_cohorts cc join public.courses c on c.id=cc.course_id
join public.books b on b.id=c.book_id join public.chapters ch on ch.book_id=b.id
join public.lessons l on l.chapter_id=ch.id join public.sessions s on s.lesson_id=l.id
where cc.cohort_id='2e887777-dd60-4d09-b116-47720856fe51' and c.slug like 'qa-l22-%' and s.status='published'
group by b.id,cc.cohort_id;

create function private.qa23_member() returns private.qa23_staff
language sql stable security definer set search_path='' as $$
 select a from private.qa23_staff a join public.cohorts c on c.id=a.cohort and c.status='active'
 join public.profiles p on p.auth_user_id=a.actor and p.status='active' and p.organization_id=c.organization_id
 where a.actor=auth.uid() and a.active and c.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee'
 and (a.kind='assistant' or (private.can_teach_cohort(c.id) and exists(select from public.organization_memberships m where m.user_id=a.actor and m.organization_id=c.organization_id and m.status='active' and m.role='teacher')))
$$;
create function private.qa23_access(b text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from private.qa23_books w join private.qa23_scope x on x.book=w.id
 join private.qa23_member() m on m.actor=x.actor and m.cohort=w.cohort where w.id::text=b)
$$;
revoke all on function private.qa23_member(),private.qa23_access(text) from public,anon;
grant execute on function private.qa23_access(text) to authenticated;
create policy qa23_upload on storage.objects for insert to authenticated with check(
 bucket_id='course-media' and split_part(name,'/',1)='qa23' and split_part(name,'/',3)=auth.uid()::text and
 name ~ '^qa23/[a-f0-9-]{36}/[a-f0-9-]{36}/[a-f0-9-]{36}[.](mp3|m4a|ogg|mp4|webm|pdf)$'
 and private.qa23_access(split_part(name,'/',2)));
create policy qa23_preview on storage.objects for select to authenticated using(
 bucket_id='course-media' and split_part(name,'/',1)='qa23' and private.qa23_access(split_part(name,'/',2)));
create policy qa23_read on storage.objects for select to anon,authenticated using(
 bucket_id='course-media' and split_part(name,'/',1)='qa23' and exists(
 select from public.lesson_resources r where r.storage_path=name and r.access_tier='free' and r.status='active'
 and r.correction_activity_id is null and r.distribution_authorized and r.published_at<=now() and private.qa_can_read_resource(r.id)));

-- Contrôler chaque fichier réel et sa provenance avant le passage en ligne.
create function private.qa23_check(w private.qa23_books) returns void language plpgsql security definer set search_path='' as $$
declare item jsonb; f jsonb; begin
 if jsonb_array_length(w.items)=0 then raise exception 'Ajoutez une séance';end if;
 for item in select value from jsonb_array_elements(w.items) loop
 if not exists(select from public.sessions where id=(item->>'id')::uuid) and jsonb_array_length(item->'files')=0 and coalesce(length(trim(item->>'summary')),0)<2 then raise exception 'Ajoutez un texte ou un fichier';end if;
 for f in select value from jsonb_array_elements(item->'files') loop
 if not exists(select from storage.objects o where o.bucket_id='course-media' and o.name=f->>'path' and o.name like 'qa23/'||w.id::text||'/%'
 and (o.metadata->>'size')::bigint>0 and o.metadata->>'mimetype' in ('audio/mpeg','audio/mp4','audio/ogg','audio/webm','video/mp4','video/webm','application/pdf'))
 then raise exception 'Fichier manquant ou format incorrect'; end if;
 if least(length(trim(coalesce(f->>'author',''))),length(trim(coalesce(f->>'source',''))),length(trim(coalesce(f->>'language',''))))<2 then raise exception 'Précisez la langue, l’auteur et la source';end if;
 end loop;end loop;
end$$;
create function private.qa23_publish(w private.qa23_books) returns void language plpgsql security definer set search_path='' as $$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';course uuid;ch uuid;lesson uuid;sid uuid;item jsonb;f jsonb;idx integer:=0;mt text;sz bigint;pos integer;
begin
 perform private.qa23_check(w);
 if w.live=0 then
 insert into public.books(id,organization_id,subject_id,title,status,published_at) values(w.id,org,w.subject,w.title,'published',now());
 insert into public.courses(organization_id,book_id,subject_id,title,slug,status,access_scope,published_at) values(org,w.id,w.subject,w.title,'qa-l23-'||w.id,'published','organization',now()) returning id into course;
 insert into public.course_cohorts(organization_id,course_id,cohort_id) values(org,course,w.cohort);
 else
 select c.id into strict course from public.courses c join public.course_cohorts cc on cc.course_id=c.id where c.book_id=w.id and cc.cohort_id=w.cohort and c.organization_id=org;
 end if;
 for item in select value from jsonb_array_elements(w.items) loop
 sid:=(item->>'id')::uuid;
 select id into ch from public.chapters where book_id=w.id and title=item->>'chapter' limit 1;
 if ch is null then
 insert into public.chapters(organization_id,book_id,title,status,published_at,order_index)
 select org,w.id,item->>'chapter','published',now(),coalesce(max(order_index),-1)+1 from public.chapters where book_id=w.id returning id into ch;
 end if;
 select l.id into lesson from public.sessions s join public.lessons l on l.id=s.lesson_id where s.id=sid and l.chapter_id=ch and l.course_id=course;
 if lesson is null then
 insert into public.lessons(organization_id,course_id,chapter_id,title,summary,order_index,status,lesson_type)
 values(org,course,ch,item->>'title',item->>'summary',idx,'published','on_demand') returning id into lesson;
 insert into public.sessions(id,organization_id,lesson_id,title,summary,status,access_tier,order_index,published_at,requires_validation)
 values(sid,org,lesson,item->>'title',item->>'summary','published','free',idx,now(),true);
 else
 update public.lessons set order_index=idx where id=lesson and order_index is distinct from idx;
 update public.sessions set order_index=idx where id=sid and order_index is distinct from idx;
 end if;
 if jsonb_array_length(item->'files')=0 and not exists(select from public.lesson_resources where session_id=sid) then
 insert into public.lesson_resources(organization_id,lesson_id,session_id,title,resource_type,status,access_tier,distribution_authorized,published_at,order_index)
 values(org,lesson,sid,item->>'title','text','active','free',true,now(),0);
 end if;
 for f in select value from jsonb_array_elements(item->'files') loop
 if exists(select from public.lesson_resources where session_id=sid and storage_path=f->>'path') then continue;end if;
 select metadata->>'mimetype',(metadata->>'size')::bigint into strict mt,sz from storage.objects where bucket_id='course-media' and name=f->>'path';
 select coalesce(max(order_index),-1)+1 into pos from public.lesson_resources where lesson_id=lesson;
 insert into public.lesson_resources(organization_id,lesson_id,session_id,title,resource_type,status,access_tier,storage_path,mime_type,file_size_bytes,author_name,source_name,description,order_index,distribution_authorized,published_at,created_by)
 values(org,lesson,sid,left(f->>'title',180),case when mt='application/pdf' then 'document' else split_part(mt,'/',1) end,'active','free',f->>'path',mt,sz,f->>'author',f->>'source',f->>'language',pos,true,now(),auth.uid());
 end loop;
 idx:=idx+1;end loop;
end$$;
revoke all on function private.qa23_check(private.qa23_books),private.qa23_publish(private.qa23_books) from public,anon,authenticated;

create function public.qa_team_v3(op text default 'list',payload jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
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
 and private.qa23_access(ch.book_id::text) and private.can_validate_profile_session(p.profile_id,s.id)
 and exists(select from public.learner_cohort_memberships lm where lm.cohort_id=m.cohort and lm.profile_id=p.profile_id and lm.status='active');
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'title',s.title,'name',lp.full_name,'items',
 (select jsonb_agg(jsonb_build_object('body',ms.body,'staff',exists(select from public.cohort_memberships cm where cm.user_id=ms.sender_user_id and cm.cohort_id=m.cohort and cm.role='teacher' and cm.status='active')) order by ms.created_at) from public.pedagogical_messages ms where ms.conversation_id=c.id)) order by c.last_message_at desc),'[]') into questions
 from public.pedagogical_conversations c join public.learner_profiles lp on lp.id=c.learner_id
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.status='open' and c.organization_id=org and private.qa23_access(ch.book_id::text)
 and exists(select from public.learner_cohort_memberships lm where lm.learner_id=lp.id and lm.cohort_id=m.cohort and lm.status='active')
 and exists(select from public.cohort_memberships cm where cm.user_id=c.teacher_user_id and cm.cohort_id=m.cohort and cm.status='active' and cm.role='teacher');
 end if;
 return jsonb_build_object('actor',m.actor,'role',m.kind,'publisher',m.publisher,'questions',questions,'checks',checks,
 'subjects',(select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name) order by s.name) from public.subjects s where s.organization_id=org and s.status='published'),
 'books',coalesce((select jsonb_agg(to_jsonb(b) order by b.title) from private.qa23_books b where private.qa23_access(b.id::text)),'[]'));
 end if;
 if op='validate' and m.kind='teacher' then
 update public.profile_session_progress p set status='validated' from public.sessions s, public.lessons l,public.chapters ch
 where p.id=(payload->>'id')::uuid and p.organization_id=org and p.session_id=s.id and s.lesson_id=l.id and l.chapter_id=ch.id
 and p.status='completed' and s.requires_validation and s.status='published' and s.version=(payload->>'version')::integer
 and private.qa23_access(ch.book_id::text) and private.can_validate_profile_session(p.profile_id,s.id)
 and exists(select from public.learner_cohort_memberships lm where lm.cohort_id=m.cohort and lm.profile_id=p.profile_id and lm.status='active');
 if not found then raise exception 'Validation indisponible'; end if;return '{}';
 elsif op='reply' and m.kind='teacher' then
 select c.id into thread from public.pedagogical_conversations c
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.id=(payload->>'id')::uuid and c.status='open' and c.organization_id=org and private.qa23_access(ch.book_id::text)
 and exists(select from public.learner_cohort_memberships lm where lm.learner_id=c.learner_id and lm.cohort_id=m.cohort and lm.status='active')
 and exists(select from public.cohort_memberships cm where cm.user_id=c.teacher_user_id and cm.cohort_id=m.cohort and cm.status='active' and cm.role='teacher') for update of c;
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
end$$;
revoke all on function public.qa_team_v3(text,jsonb) from public,anon;
grant execute on function public.qa_team_v3(text,jsonb) to authenticated;
create or replace function public.qa_study_v3(p_profile uuid,p_action text default 'list',p_session uuid default null,
 p_resource uuid default null,p_seconds integer default null,p_body text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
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
end$$;
revoke all on function public.qa_study_v3(uuid,text,uuid,uuid,integer,text) from public,anon;
grant execute on function public.qa_study_v3(uuid,text,uuid,uuid,integer,text) to authenticated;
