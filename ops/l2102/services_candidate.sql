-- L2.10.2. Candidate only. Use one transaction with the other three candidates.
-- No service role, course fixtures or identities imported. Private schema must stay outside the Data API.
do $$begin
 if not exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f') then raise exception 'Organisation cible absente'; end if;
end$$;
create table private.kv3_workspace(
 organization_id uuid primary key references public.organizations(id),
 cohort_id uuid unique not null references public.cohorts(id)
);
alter table private.kv3_workspace enable row level security;
revoke all on private.kv3_workspace from public,anon,authenticated;
create table private.kv3_23_books (
 id uuid not null,
 cohort uuid not null,
 subject uuid not null,
 title text not null,
 items jsonb not null default '[]'::jsonb,
 rev integer not null default 1,
 stage text not null default 'draft'::text,
 reason text,
 live integer not null default 0,
 PRIMARY KEY (id),
 CHECK ((stage = ANY (ARRAY['draft'::text, 'review'::text, 'changes'::text, 'approved'::text, 'published'::text]))),
 CHECK (((length(btrim(title)) >= 2) AND (length(btrim(title)) <= 145)))
);
alter table private.kv3_23_books enable row level security;
revoke all on private.kv3_23_books from public,anon,authenticated;
create table private.kv3_23_log (
 book uuid not null,
 rev integer not null,
 stage text not null,
 actor uuid,
 snapshot jsonb,
 note text,
 at timestamp with time zone not null default clock_timestamp(),
 PRIMARY KEY (book, rev, stage)
);
alter table private.kv3_23_log enable row level security;
revoke all on private.kv3_23_log from public,anon,authenticated;
create table private.kv3_23_scope (
 actor uuid not null,
 book uuid not null,
 PRIMARY KEY (actor, book)
);
alter table private.kv3_23_scope enable row level security;
revoke all on private.kv3_23_scope from public,anon,authenticated;
create table private.kv3_23_staff (
 actor uuid not null,
 cohort uuid not null,
 kind text not null,
 publisher boolean not null default false,
 active boolean not null default true,
 CHECK (((NOT publisher) OR (kind = 'teacher'::text))),
 CHECK ((kind = ANY (ARRAY['assistant'::text, 'teacher'::text]))),
 PRIMARY KEY (actor)
);
alter table private.kv3_23_staff enable row level security;
revoke all on private.kv3_23_staff from public,anon,authenticated;
create table private.kv3_24_groups (
 id uuid not null,
 invite text not null default upper(substr(replace((gen_random_uuid())::text, '-'::text, ''::text), 1, 12)),
 pilot boolean not null default false,
 UNIQUE (invite),
 PRIMARY KEY (id)
);
alter table private.kv3_24_groups enable row level security;
revoke all on private.kv3_24_groups from public,anon,authenticated;
create table private.kv3_24_lessons (
 id uuid not null,
 task text,
 room_url text,
 replay_private text,
 PRIMARY KEY (id),
 CHECK ((length(task) <= 1500))
);
alter table private.kv3_24_lessons enable row level security;
revoke all on private.kv3_24_lessons from public,anon,authenticated;
create table private.kv3_24_requests (
 group_id uuid not null,
 learner uuid not null,
 requested_by uuid not null,
 PRIMARY KEY (group_id, learner)
);
alter table private.kv3_24_requests enable row level security;
revoke all on private.kv3_24_requests from public,anon,authenticated;
create table private.kv3_24_voice (
 id uuid not null default gen_random_uuid(),
 lesson uuid not null,
 learner uuid not null,
 path text not null,
 sent_at timestamp with time zone not null default now(),
 sender uuid not null,
 correction text,
 corrected_by uuid,
 corrected_at timestamp with time zone,
 UNIQUE (correction),
 UNIQUE (path),
 PRIMARY KEY (id)
);
alter table private.kv3_24_voice enable row level security;
revoke all on private.kv3_24_voice from public,anon,authenticated;
CREATE INDEX kv3_24_voice_work ON private.kv3_24_voice USING btree (lesson, learner, sent_at);
create table private.kv3_26_questions (
 question_id uuid not null,
 concept text not null,
 kind text not null,
 hint text not null,
 correction text not null,
 fragments text[] not null default '{}'::text[],
 source text not null,
 CHECK ((kind = ANY (ARRAY['vocabulaire'::text, 'grammaire'::text, 'comprehension'::text, 'memorisation'::text]))),
 PRIMARY KEY (question_id)
);
alter table private.kv3_26_questions enable row level security;
revoke all on private.kv3_26_questions from public,anon,authenticated;
create table private.kv3_26_quizzes (
 quiz_id uuid not null,
 PRIMARY KEY (quiz_id)
);
alter table private.kv3_26_quizzes enable row level security;
revoke all on private.kv3_26_quizzes from public,anon,authenticated;
create table private.kv3_26_review_events (
 profile_id uuid not null,
 request_id uuid not null,
 actor_user_id uuid not null,
 question_id uuid not null,
 option_id uuid not null,
 is_correct boolean not null,
 answered_at timestamp with time zone not null default now(),
 PRIMARY KEY (profile_id, request_id)
);
alter table private.kv3_26_review_events enable row level security;
revoke all on private.kv3_26_review_events from public,anon,authenticated;
create table private.kv3_26_review_state (
 profile_id uuid not null,
 concept text not null,
 question_id uuid not null,
 streak integer not null,
 attempts integer not null,
 errors integer not null,
 next_due timestamp with time zone not null,
 last_correct boolean not null,
 last_answered_at timestamp with time zone not null default now(),
 CHECK ((attempts > 0)),
 CHECK (((errors >= 0) AND (errors <= attempts))),
 PRIMARY KEY (profile_id, concept),
 CHECK (((streak >= 0) AND (streak <= 5)))
);
alter table private.kv3_26_review_state enable row level security;
revoke all on private.kv3_26_review_state from public,anon,authenticated;
create table private.kv3_26_submissions (
 profile_id uuid not null,
 request_id uuid not null,
 quiz_id uuid not null,
 answer_fingerprint text not null,
 attempt_id uuid not null,
 PRIMARY KEY (profile_id, request_id)
);
alter table private.kv3_26_submissions enable row level security;
revoke all on private.kv3_26_submissions from public,anon,authenticated;
create table private.kv3_27_preferences (
 organization_id uuid not null,
 user_id uuid not null,
 revision boolean not null default true,
 live boolean not null default true,
 homework boolean not null default true,
 parent boolean not null default true,
 lead_minutes integer not null default 60,
 updated_at timestamp with time zone not null default now(),
 CHECK ((lead_minutes = ANY (ARRAY[15, 60, 1440]))),
 PRIMARY KEY (organization_id, user_id)
);
alter table private.kv3_27_preferences enable row level security;
revoke all on private.kv3_27_preferences from public,anon,authenticated;
create table private.kv3_27_reads (
 organization_id uuid not null,
 user_id uuid not null,
 event_id text not null,
 read_at timestamp with time zone not null default now(),
 CHECK ((event_id ~ '^[0-9a-f]{32}$'::text)),
 PRIMARY KEY (organization_id, user_id, event_id)
);
alter table private.kv3_27_reads enable row level security;
revoke all on private.kv3_27_reads from public,anon,authenticated;
create table private.kv3_28_log (
 id uuid not null default gen_random_uuid(),
 at timestamp with time zone not null default clock_timestamp(),
 actor uuid not null,
 action text not null,
 target uuid not null,
 label text not null,
 before_data jsonb,
 after_data jsonb,
 PRIMARY KEY (id)
);
alter table private.kv3_28_log enable row level security;
revoke all on private.kv3_28_log from public,anon,authenticated;
CREATE INDEX kv3_28_log_time ON private.kv3_28_log USING btree (at DESC);
create table private.kv3_28_queue (
 id uuid not null default gen_random_uuid(),
 book uuid not null,
 rev integer not null,
 author uuid not null,
 created timestamp with time zone not null default now(),
 old_value jsonb not null,
 new_value jsonb not null,
 PRIMARY KEY (id)
);
alter table private.kv3_28_queue enable row level security;
revoke all on private.kv3_28_queue from public,anon,authenticated;
CREATE UNIQUE INDEX kv3_28_one ON private.kv3_28_queue USING btree (book);
create table private.kv3_resource_grants (
 resource_id uuid not null,
 user_id uuid not null,
 starts_at timestamp with time zone not null default now(),
 ends_at timestamp with time zone not null,
 revoked_at timestamp with time zone,
 CHECK ((ends_at > starts_at)),
 PRIMARY KEY (resource_id, user_id)
);
alter table private.kv3_resource_grants enable row level security;
revoke all on private.kv3_resource_grants from public,anon,authenticated;
alter table private.kv3_23_books add FOREIGN KEY (cohort) REFERENCES public.cohorts(id);
alter table private.kv3_23_books add FOREIGN KEY (subject) REFERENCES public.subjects(id);
alter table private.kv3_23_log add FOREIGN KEY (book) REFERENCES private.kv3_23_books(id) ON DELETE CASCADE;
alter table private.kv3_23_scope add FOREIGN KEY (actor) REFERENCES private.kv3_23_staff(actor) ON DELETE CASCADE;
alter table private.kv3_23_scope add FOREIGN KEY (book) REFERENCES private.kv3_23_books(id) ON DELETE CASCADE;
alter table private.kv3_23_staff add FOREIGN KEY (actor) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table private.kv3_23_staff add FOREIGN KEY (cohort) REFERENCES public.cohorts(id) ON DELETE CASCADE;
alter table private.kv3_24_groups add FOREIGN KEY (id) REFERENCES public.cohorts(id) ON DELETE CASCADE;
alter table private.kv3_24_lessons add FOREIGN KEY (id) REFERENCES public.live_sessions(id) ON DELETE CASCADE;
alter table private.kv3_24_requests add FOREIGN KEY (group_id) REFERENCES private.kv3_24_groups(id) ON DELETE CASCADE;
alter table private.kv3_24_requests add FOREIGN KEY (learner) REFERENCES public.learner_profiles(id) ON DELETE CASCADE;
alter table private.kv3_24_voice add FOREIGN KEY (learner) REFERENCES public.learner_profiles(id);
alter table private.kv3_24_voice add FOREIGN KEY (lesson) REFERENCES private.kv3_24_lessons(id);
alter table private.kv3_26_questions add FOREIGN KEY (question_id) REFERENCES public.quiz_questions(id) ON DELETE CASCADE;
alter table private.kv3_26_quizzes add FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;
alter table private.kv3_26_review_events add FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table private.kv3_26_review_events add FOREIGN KEY (option_id) REFERENCES public.quiz_options(id) ON DELETE CASCADE;
alter table private.kv3_26_review_events add FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table private.kv3_26_review_events add FOREIGN KEY (question_id) REFERENCES private.kv3_26_questions(question_id) ON DELETE CASCADE;
alter table private.kv3_26_review_state add FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table private.kv3_26_review_state add FOREIGN KEY (question_id) REFERENCES private.kv3_26_questions(question_id) ON DELETE CASCADE;
alter table private.kv3_26_submissions add FOREIGN KEY (attempt_id) REFERENCES public.quiz_attempts(id) ON DELETE CASCADE;
alter table private.kv3_26_submissions add FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
alter table private.kv3_26_submissions add FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;
alter table private.kv3_27_preferences add FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;
alter table private.kv3_27_preferences add FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table private.kv3_27_reads add FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;
alter table private.kv3_27_reads add FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table private.kv3_28_queue add FOREIGN KEY (book) REFERENCES private.kv3_23_books(id);
alter table private.kv3_resource_grants add FOREIGN KEY (resource_id) REFERENCES public.lesson_resources(id) ON DELETE CASCADE;
alter table private.kv3_resource_grants add FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
create table public.profile_media_favorites(
 organization_id uuid not null references public.organizations(id) on delete cascade,
 profile_id uuid not null references public.profiles(id) on delete cascade,
 recording_id uuid not null,
 created_at timestamptz not null default now(),
 primary key(profile_id,recording_id),
 foreign key(recording_id,organization_id) references public.majliss_recordings(id,organization_id) on delete cascade
);
alter table public.profile_media_favorites enable row level security;
revoke all on public.profile_media_favorites from anon,authenticated;
grant select,insert,delete on public.profile_media_favorites to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_can_read_resource(resource uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists (
 select 1 from public.lesson_resources r
 join public.sessions s on s.id=r.session_id and s.lesson_id=r.lesson_id
 join public.lessons l on l.id=s.lesson_id
 join public.chapters c on c.id=l.chapter_id
 join public.books b on b.id=c.book_id
 join public.subjects d on d.id=b.subject_id
 where r.id=resource and r.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f' and s.published_at<=now() and r.organization_id=s.organization_id
 and r.organization_id=l.organization_id and r.organization_id=c.organization_id
 and r.organization_id=b.organization_id and r.organization_id=d.organization_id
 and r.status='active' and r.distribution_authorized is true and r.published_at<=now()
 and s.status='published' and l.status='published' and c.status='published'
 and b.status='published' and d.status='published'
 and s.access_tier in ('free','premium') and r.access_tier in ('free','premium')
 and ((s.access_tier='free' and r.access_tier='free') or (
 r.correction_activity_id is null and private.is_organization_member(r.organization_id)
 and exists(select 1 from private.kv3_resource_grants g where g.resource_id=r.id
 and g.user_id=auth.uid() and g.revoked_at is null and now()>=g.starts_at and now()<g.ends_at)
 )));
$function$;
revoke all on function private.kv3_can_read_resource(uuid) from public,anon,authenticated;
grant execute on function private.kv3_can_read_resource(uuid) to anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_23_member()
 RETURNS private.kv3_23_staff
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a from private.kv3_23_staff a join public.cohorts c on c.id=a.cohort and c.status='active'
 join public.profiles p on p.auth_user_id=a.actor and p.status='active' and p.organization_id=c.organization_id
 join private.kv3_workspace w on w.cohort_id=c.id and w.organization_id=c.organization_id
 where a.actor=auth.uid() and a.active and c.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
 and (a.kind='assistant' or (private.can_teach_cohort(c.id) and exists(select from public.organization_memberships m where m.user_id=a.actor and m.organization_id=c.organization_id and m.status='active' and m.role='teacher')))
$function$;
revoke all on function private.kv3_23_member() from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_23_access(b text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from private.kv3_23_books w join private.kv3_23_scope x on x.book=w.id
 join private.kv3_23_member() m on m.actor=x.actor and m.cohort=w.cohort where w.id::text=b)
$function$;
revoke all on function private.kv3_23_access(text) from public,anon,authenticated;
grant execute on function private.kv3_23_access(text) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_23_check(w private.kv3_23_books)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end$function$;
revoke all on function private.kv3_23_check(private.kv3_23_books) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_23_publish(w private.kv3_23_books)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';course uuid;ch uuid;lesson uuid;sid uuid;item jsonb;f jsonb;idx integer:=0;mt text;sz bigint;pos integer;
begin
 perform private.kv3_23_check(w);
 if w.live=0 then
 insert into public.books(id,organization_id,subject_id,title,status,published_at) values(w.id,org,w.subject,w.title,'published',now());
 insert into public.courses(organization_id,book_id,subject_id,title,slug,status,access_scope,published_at) values(org,w.id,w.subject,w.title,'karanta-v3-'||w.id,'published','organization',now()) returning id into course;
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
end$function$;
revoke all on function private.kv3_23_publish(private.kv3_23_books) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_23_unused(path text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select split_part(path,'/',1)='qa23' and split_part(path,'/',3)=auth.uid()::text
 and private.kv3_23_access(split_part(path,'/',2))
 and not exists(select from public.lesson_resources r where r.storage_path=path)
 and not exists(select from private.kv3_23_books b, jsonb_array_elements(b.items) it, jsonb_array_elements(it->'files') f where f->>'path'=path)
$function$;
revoke all on function private.kv3_23_unused(text) from public,anon,authenticated;
grant execute on function private.kv3_23_unused(text) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_24_teacher(g uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from private.kv3_24_groups q join public.cohorts c on c.id=q.id
 where q.id=g and c.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
 and (private.kv3_23_member()).kind='teacher' and private.can_teach_cohort(g)
 and exists(select from public.cohort_memberships cm where cm.cohort_id=g and cm.user_id=auth.uid() and cm.role='teacher' and cm.status='active'))
$function$;
revoke all on function private.kv3_24_teacher(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_24_family(l uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.learner_profiles p join public.profiles pr on pr.id=p.profile_id
 join public.organization_memberships m on m.organization_id=p.organization_id and m.user_id=auth.uid() and m.status='active'
 where p.id=l and pr.organization_id=p.organization_id and pr.status='active' and p.status='active' and p.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
 and private.can_act_as_profile(p.profile_id) and ((p.user_id=auth.uid() and m.role='learner') or (p.guardian_user_id=auth.uid() and m.role='parent')))
$function$;
revoke all on function private.kv3_24_family(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_24_audio(pathname text, writing boolean)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select pathname ~ '^qa24/[a-f0-9-]{36}/[a-f0-9-]{36}/(work|reply)/[a-f0-9-]{36}[.](webm|mp3|m4a|ogg|wav)$' and exists(
 select from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id
 join public.cohorts c on c.id=s.cohort_id
 join public.learner_cohort_memberships lm on lm.cohort_id=c.id and lm.status='active'
 where s.organization_id=c.organization_id and lm.organization_id=c.organization_id and s.id::text=split_part(pathname,'/',2) and lm.learner_id::text=split_part(pathname,'/',3)
 and s.status<>'cancelled' and nullif(x.task,'') is not null
 and case when writing then c.status='active' and case when split_part(pathname,'/',4)='reply' then private.kv3_24_teacher(c.id) else private.kv3_24_family(lm.learner_id) end
 else (private.kv3_24_teacher(c.id) or private.kv3_24_family(lm.learner_id))
 and exists(select from private.kv3_24_voice v where v.lesson=s.id and v.learner=lm.learner_id and pathname in(v.path,v.correction)) end)
$function$;
revoke all on function private.kv3_24_audio(text,boolean) from public,anon,authenticated;
grant execute on function private.kv3_24_audio(text,boolean) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_242_class_scope(p_profile uuid, p_course uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.learner_cohort_memberships lm join public.cohorts c on c.id=lm.cohort_id
 join public.course_cohorts cc on cc.cohort_id=c.id and cc.organization_id=c.organization_id
 where lm.profile_id=p_profile and lm.status='active' and c.status='active'
 and cc.course_id=p_course and lm.organization_id=c.organization_id and private.kv3_24_teacher(c.id))
$function$;
revoke all on function private.kv3_242_class_scope(uuid,uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_242_no_public_room()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.join_url is not null and exists(select from private.kv3_24_groups q where q.id=new.cohort_id) then
 raise exception 'Lien privé : utiliser la planification V3';
 end if;
 return new;
end$function$;
revoke all on function private.kv3_242_no_public_room() from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_282_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.replay_url is not null and exists(select from private.kv3_24_groups g where g.id=new.cohort_id) then raise exception 'Utiliser le planning V3';end if;
 return new;
end$function$;
revoke all on function private.kv3_282_guard() from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_25_public_recording(rid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.majliss_recordings r
 join public.majliss_villages v on v.id=r.village_id and v.organization_id=r.organization_id
 join public.majliss_teachers t on t.id=r.teacher_id and t.organization_id=r.organization_id
 join public.majliss_teacher_villages tv on tv.village_id=v.id and tv.teacher_id=t.id and tv.organization_id=r.organization_id
 where r.id=rid and r.status='published' and r.published_at<=now() and r.access_tier='free'
 and r.review_status='approved' and r.processing_status in ('ready','needs_normalization')
 and v.status='published' and v.published_at<=now() and t.status='published' and t.published_at<=now());
$function$;
revoke all on function private.kv3_25_public_recording(uuid) from public,anon,authenticated;
grant execute on function private.kv3_25_public_recording(uuid) to anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_25_storage_visible(pathname text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.majliss_recordings r where r.storage_bucket='majliss-ingestion' and r.storage_path=pathname
 and (private.kv3_25_public_recording(r.id) or r.uploaded_by=auth.uid() or private.can_manage_learning(r.organization_id)));
$function$;
revoke all on function private.kv3_25_storage_visible(text) from public,anon,authenticated;
grant execute on function private.kv3_25_storage_visible(text) to anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_registered(qid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from private.kv3_26_quizzes where quiz_id=qid)
$function$;
revoke all on function private.kv3_26_registered(uuid) from public,anon,authenticated;
grant execute on function private.kv3_26_registered(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_registered_attempt(aid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.quiz_attempts a where a.id=aid and private.kv3_26_registered(a.quiz_id))
$function$;
revoke all on function private.kv3_26_registered_attempt(uuid) from public,anon,authenticated;
grant execute on function private.kv3_26_registered_attempt(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_profile(pid uuid, org uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select auth.uid() is not null and private.can_act_as_profile(pid)
 and exists(select from public.profiles p where p.id=pid and p.organization_id=org and p.status='active')
 and exists(select from public.organization_memberships m where m.user_id=auth.uid() and m.organization_id=org and m.status='active' and m.role in ('learner','parent'))
$function$;
revoke all on function private.kv3_26_profile(uuid,uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_available(qid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(
 select from private.kv3_26_quizzes x join public.quizzes q on q.id=x.quiz_id
 join public.activities a on a.id=q.activity_id and a.legacy_quiz_id=q.id and a.organization_id=q.organization_id
 join public.sessions s on s.id=a.session_id and s.lesson_id=q.lesson_id and s.organization_id=q.organization_id
 join public.lessons l on l.id=s.lesson_id and l.organization_id=q.organization_id
 where q.id=qid and q.status='published' and a.status='published' and a.published_at<=now()
 and s.status='published' and s.access_tier='free' and s.published_at<=now() and l.status='published'
 and q.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
 and exists(select from public.lesson_resources r where r.session_id=s.id and r.access_tier='free' and r.correction_activity_id is null and private.kv3_can_read_resource(r.id))
 )
$function$;
revoke all on function private.kv3_26_available(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_quiz_read(qid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select not private.kv3_26_registered(qid) or private.kv3_26_available(qid) or coalesce(private.can_edit_quiz(qid),false)
 or exists(select from public.quizzes q where q.id=qid and private.can_manage_learning(q.organization_id))
$function$;
revoke all on function private.kv3_26_quiz_read(uuid) from public,anon,authenticated;
grant execute on function private.kv3_26_quiz_read(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_question_read(qid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.quiz_questions q where q.id=qid and private.kv3_26_quiz_read(q.quiz_id))
$function$;
revoke all on function private.kv3_26_question_read(uuid) from public,anon,authenticated;
grant execute on function private.kv3_26_question_read(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_attempt_read(aid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(select from public.quiz_attempts a where a.id=aid and (private.can_act_as_profile(a.profile_id) or private.can_manage_learning(a.organization_id) or private.can_teach_profile(a.profile_id)))
$function$;
revoke all on function private.kv3_26_attempt_read(uuid) from public,anon,authenticated;
grant execute on function private.kv3_26_attempt_read(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_apply_answer(pid uuid, qid uuid, correct boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare k text; nxt timestamptz; prev private.kv3_26_review_state; step integer; t timestamptz:=now();
begin
 select concept into strict k from private.kv3_26_questions where question_id=qid;
 perform pg_advisory_xact_lock(hashtextextended(pid::text||':'||k,0));
 select * into prev from private.kv3_26_review_state where profile_id=pid and concept=k;
 if not correct then step:=0;nxt:=t+interval '10 minutes';
 elsif prev.profile_id is null then step:=1;nxt:=t+interval '1 day';
 elsif prev.next_due>t then step:=prev.streak;nxt:=prev.next_due;
 else step:=least(prev.streak+1,5);nxt:=t+make_interval(days=>(array[1,3,7,14,30])[step]);end if;
 insert into private.kv3_26_review_state(profile_id,concept,question_id,streak,attempts,errors,next_due,last_correct,last_answered_at)
 values(pid,k,qid,step,1,case when correct then 0 else 1 end,nxt,correct,t)
 on conflict(profile_id,concept) do update set question_id=excluded.question_id,streak=excluded.streak,attempts=private.kv3_26_review_state.attempts+1,errors=private.kv3_26_review_state.errors+case when correct then 0 else 1 end,next_due=excluded.next_due,last_correct=excluded.last_correct,last_answered_at=excluded.last_answered_at;
end$function$;
revoke all on function private.kv3_26_apply_answer(uuid,uuid,boolean) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_after_quiz_answer()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare pid uuid;
begin
 if exists(select from private.kv3_26_questions where question_id=new.question_id) then
 select profile_id into strict pid from public.quiz_attempts where id=new.attempt_id and status='graded';
 perform private.kv3_26_apply_answer(pid,new.question_id,new.is_correct);
 end if;
 return new;
end$function$;
revoke all on function private.kv3_26_after_quiz_answer() from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_validate_answers(qid uuid, answers jsonb)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n integer;
begin
 if not private.kv3_26_available(qid) then raise exception 'Quiz indisponible' using errcode='42501';end if;
 select count(*) into n from public.quiz_questions where quiz_id=qid;
 if jsonb_typeof(answers) is distinct from 'array' or n=0 then raise exception 'Réponses invalides' using errcode='22023';end if;
 if jsonb_array_length(answers)<>n or (select count(distinct x->>'question_id') from jsonb_array_elements(answers) x)<>n then raise exception 'Une réponse par question est requise' using errcode='22023';end if;
 if exists(select from jsonb_array_elements(answers) x where jsonb_typeof(x->'selected_option_ids') is distinct from 'array') then raise exception 'Option invalide' using errcode='22023';end if;
 if exists(select from jsonb_array_elements(answers) x
 left join public.quiz_questions q on q.id=(x->>'question_id')::uuid and q.quiz_id=qid
 left join public.quiz_options o on o.question_id=q.id and o.id=(x->'selected_option_ids'->>0)::uuid
 where q.id is null or o.id is null or jsonb_array_length(x->'selected_option_ids')<>1) then raise exception 'Option invalide' using errcode='22023';end if;
end$function$;
revoke all on function private.kv3_26_validate_answers(uuid,jsonb) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_feedback(qid uuid, oid uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select jsonb_build_object('question_id',q.id,'is_correct',coalesce(k.is_correct,false),'correct_option_ids',(
 select jsonb_agg(o2.id order by o2.order_index) from public.quiz_options o2 join public.quiz_option_keys k2 on k2.option_id=o2.id and k2.is_correct where o2.question_id=q.id
 ),'explanation',m.correction,'source',m.source)
 from public.quiz_questions q join private.kv3_26_questions m on m.question_id=q.id
 join public.quiz_options o on o.question_id=q.id and o.id=oid join public.quiz_option_keys k on k.option_id=o.id where q.id=qid
$function$;
revoke all on function private.kv3_26_feedback(uuid,uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_26_question_json(qid uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select jsonb_build_object('id',q.id,'prompt',q.prompt,'kind',m.kind,'hint',m.hint,'fragments',m.fragments,'options',
 coalesce((select jsonb_agg(jsonb_build_object('id',o.id,'label',o.label) order by o.order_index) from public.quiz_options o where o.question_id=q.id),'[]'::jsonb))
 from public.quiz_questions q join private.kv3_26_questions m on m.question_id=q.id where q.id=qid
$function$;
revoke all on function private.kv3_26_question_json(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_27_events(org uuid, prefs jsonb)
 RETURNS TABLE(id text, kind text, title text, body text, subject text, profile uuid, target text, is_child boolean, when_at timestamp with time zone, event_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 with
 own as materialized (
  select p.id from public.profiles p where p.organization_id=org and p.auth_user_id=auth.uid() and p.status='active'
 ),
 family as materialized (
  select p.id,coalesce(nullif(p.preferred_name,''),p.full_name) as display_name,
   not exists(select from own o where o.id=p.id) as child
  from public.profiles p
  where p.organization_id=org and p.status='active' and private.kv3_26_profile(p.id,org)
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
  join private.kv3_24_groups g on g.id=c.id
  where l.status='active' and private.kv3_24_family(l.id)
 ),
 teacher_classes as materialized (
  select c.id from public.cohorts c join private.kv3_24_groups g on g.id=c.id
  where c.organization_id=org and c.status='active' and private.kv3_24_teacher(c.id)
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
  from public.live_sessions m join private.kv3_24_lessons x on x.id=m.id
  where m.organization_id=org and exists(select from scope s where s.cohort=m.cohort_id)
 ),
 due as (
  select f.id,f.child,f.display_name,count(*) as n,max(r.next_due) as due_at,
   md5(string_agg(r.concept||':'||extract(epoch from r.next_due)::text,'|' order by r.concept)) as version
  from family f join private.kv3_26_review_state r on r.profile_id=f.id
  join public.quiz_questions qq on qq.id=r.question_id join public.quizzes q on q.id=qq.quiz_id and q.organization_id=org
  where (prefs->>'revision')::boolean and r.next_due<=now() and private.kv3_26_available(q.id)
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
 from family_classes f join meetings m on m.cohort_id=f.cohort join private.kv3_24_voice v on v.lesson=m.id and v.learner=f.learner
 where (prefs->>'homework')::boolean and m.status<>'cancelled' and v.correction is not null and v.corrected_at>=now()-interval '30 days'
  and private.kv3_24_audio(v.correction,false)
  and exists(select from storage.objects o where o.bucket_id='homework' and o.name=v.correction)
 union all
 select md5('homework:'||v.id),'homework','Devoir audio à corriger',m.title,t.display_name,null::uuid,'class',false,v.sent_at,v.sent_at
 from teacher_learners t join meetings m on m.cohort_id=t.cohort join private.kv3_24_voice v on v.lesson=m.id and v.learner=t.learner
 where (prefs->>'homework')::boolean and m.status<>'cancelled' and v.correction is null and v.sent_at>=now()-interval '30 days'
  and private.kv3_24_audio(v.path,false)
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
   or (s.access_tier='free' and exists(select from public.lesson_resources r where r.session_id=s.id and private.kv3_can_read_resource(r.id) and r.access_tier='free' and r.correction_activity_id is null)))
$function$;
revoke all on function private.kv3_27_events(uuid,jsonb) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_27_rpc(p_action text, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 actor uuid:=auth.uid();
 own uuid; family_role boolean; parent_role boolean; teacher_role boolean;
 pref jsonb; eid text; unread_count integer; total_count integer; items jsonb;
begin
 if actor is null then raise exception 'Connexion requise' using errcode='42501';end if;
 select p.id into own from public.profiles p where p.organization_id=org and p.auth_user_id=actor and p.status='active' order by p.created_at,p.id limit 1;
 select exists(select from public.organization_memberships m where m.organization_id=org and m.user_id=actor and m.status='active' and m.role in('learner','parent')),
 exists(select from public.organization_memberships m where m.organization_id=org and m.user_id=actor and m.status='active' and m.role='parent')
 into family_role,parent_role;
 teacher_role:=coalesce((private.kv3_23_member()).kind='teacher',false);
 if own is null or not(family_role or teacher_role) then
 raise exception 'Notifications non disponibles pour ce compte' using errcode='42501';end if;
 if jsonb_typeof(p_payload) is distinct from 'object' then raise exception 'Paramètres invalides' using errcode='22023';end if;
 select jsonb_build_object('revision',x.revision,'live',x.live,'homework',x.homework,'parent',x.parent,'lead_minutes',x.lead_minutes) into pref
 from private.kv3_27_preferences x where x.organization_id=org and x.user_id=actor;
 pref:=coalesce(pref,'{"revision":true,"live":true,"homework":true,"parent":true,"lead_minutes":60}'::jsonb);
 if p_action='settings' then
  if p_payload-array['revision','live','homework','parent','lead_minutes']<>'{}'::jsonb
  or exists(select from unnest(array['revision','live','homework','parent']) k where jsonb_typeof(p_payload->k) is distinct from 'boolean')
  or jsonb_typeof(p_payload->'lead_minutes') is distinct from 'number'
  or coalesce(p_payload->>'lead_minutes','') not in('15','60','1440') then
   raise exception 'Préférences invalides' using errcode='22023';end if;
  insert into private.kv3_27_preferences(organization_id,user_id,revision,live,homework,parent,lead_minutes)
  values(org,actor,(p_payload->>'revision')::boolean,(p_payload->>'live')::boolean,(p_payload->>'homework')::boolean,(p_payload->>'parent')::boolean,(p_payload->>'lead_minutes')::int)
  on conflict(organization_id,user_id) do update set revision=excluded.revision,live=excluded.live,homework=excluded.homework,parent=excluded.parent,lead_minutes=excluded.lead_minutes,updated_at=now();
  pref:=p_payload;
 elsif p_action in('read','unread') then
  eid:=p_payload->>'id';
  if eid is null or eid !~ '^[0-9a-f]{32}$' or p_payload-'id'<>'{}'::jsonb or not exists(select from private.kv3_27_events(org,pref) e where e.id=eid) then
   raise exception 'Notification inaccessible' using errcode='42501';end if;
  if p_action='read' then
   insert into private.kv3_27_reads(organization_id,user_id,event_id) values(org,actor,eid) on conflict do nothing;
  else
   delete from private.kv3_27_reads r where r.organization_id=org and r.user_id=actor and r.event_id=eid;
  end if;
 elsif p_action='read_all' then
  if p_payload<>'{}'::jsonb then raise exception 'Paramètres invalides' using errcode='22023';end if;
  insert into private.kv3_27_reads(organization_id,user_id,event_id)
  select org,actor,e.id from private.kv3_27_events(org,pref) e on conflict do nothing;
 elsif p_action is distinct from 'list' or p_payload<>'{}'::jsonb then raise exception 'Action invalide' using errcode='22023';
 end if;
 with events as materialized (
  select e.*,r.read_at from private.kv3_27_events(org,pref) e
  left join private.kv3_27_reads r on r.organization_id=org and r.user_id=actor and r.event_id=e.id
 ), recent as (
  select * from events order by (read_at is null) desc,event_at desc,id limit 100
 )
 select (select count(*) from events where read_at is null),(select count(*) from events),
  coalesce((select jsonb_agg(to_jsonb(recent) order by (read_at is null) desc,event_at desc,id) from recent),'[]'::jsonb)
 into unread_count,total_count,items;
 return jsonb_build_object('owner_profile',own,'family',family_role,'parent',parent_role,'teacher',teacher_role,'preferences',pref,
  'unread',unread_count,'total',total_count,'items',items);
end$function$;
revoke all on function private.kv3_27_rpc(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_27_rpc(text,jsonb) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_28_nodes(bid uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 with b as (select w.id,w.title,w.subject from private.kv3_23_books w join public.books b on b.id=w.id
 where w.id=bid and b.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'),
 ch as (select c.* from public.chapters c join b on b.id=c.book_id where c.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'),
 sess as (select s.*,l.chapter_id,l.order_index as pos from public.sessions s join public.lessons l on l.id=s.lesson_id
 join ch on ch.id=l.chapter_id and ch.organization_id=s.organization_id and l.organization_id=ch.organization_id)
 select coalesce(jsonb_agg(x order by x.pos,x.id),'[]') from (
 select 'book' kind,b.id,b.subject parent,b.title,0 pos,null::text summary,null::text tier,true allowed from b
 union all select 'chapter',id,book_id,title,order_index,null,null,true from ch
 union all select 'session',id,chapter_id,title,pos,summary,null,true from sess
 union all select 'resource',r.id,r.session_id,r.title,r.order_index,null,r.access_tier,
 r.distribution_authorized is true and r.status='active' and r.correction_activity_id is null
 from public.lesson_resources r join sess s on s.id=r.session_id and s.organization_id=r.organization_id and r.lesson_id=s.lesson_id
 ) x
$function$;
revoke all on function private.kv3_28_nodes(uuid) from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_28_admin(op text, p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f'; a uuid:=auth.uid(); workspace_id uuid;
 manager boolean; teacher boolean; target_id uuid:=(p->>'id')::uuid; uid uuid:=(p->>'user')::uuid;
 bid uuid:=(p->>'book')::uuid; dest uuid; n jsonb; other jsonb; old jsonb; val jsonb; nodes jsonb;
 w private.kv3_23_books; req private.kv3_28_queue; k text; label text; title text:=btrim(p->>'title'); state text:=p->>'status';
 role_name text:=p->>'role'; idx int; j int; prev int; nxt int; item jsonb; details jsonb; queue jsonb; sid uuid;
begin
 select c.id into workspace_id from private.kv3_workspace w0 join public.cohorts c on c.id=w0.cohort_id where c.status='active' and w0.organization_id=org and c.organization_id=org;
 if a is null or not exists(select from public.profiles where organization_id=org and auth_user_id=a and status='active') then raise exception 'Accès refusé' using errcode='42501';end if;
 manager:=exists(select from public.organization_memberships where user_id=a and organization_id=org and role in('owner','admin') and status='active');
 teacher:=coalesce((private.kv3_23_member()).kind='teacher',false);
 if op='access' then return jsonb_build_object('admin',manager);end if;
 if not manager and not(teacher and op in('queue','approve','reject')) then raise exception 'Accès refusé' using errcode='42501';end if;
 if op in('list','queue') then
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'book',q.book,'title',b.title,'old',q.old_value,'next',q.new_value,'created',q.created,'stale',q.rev<>b.rev or b.stage<>'published') order by q.created),'[]') into queue
 from private.kv3_28_queue q join private.kv3_23_books b on b.id=q.book and b.cohort=workspace_id
 where manager or (teacher and private.kv3_23_access(b.id::text) and exists(select from public.courses c where c.book_id=b.id and c.organization_id=org and private.can_teach_course(c.id)));
 if op='queue' then return queue;end if;
 return jsonb_build_object('actor',a,'queue',queue,
 'people',coalesce((select jsonb_agg(jsonb_build_object('id',pr.auth_user_id,'name',pr.full_name,'staff',st.kind,'enabled',st.active,
 'roles',coalesce((select jsonb_object_agg(m.role,m.status) from public.organization_memberships m where m.user_id=pr.auth_user_id and m.organization_id=org),'{}')) order by pr.full_name)
 from public.profiles pr left join private.kv3_23_staff st on st.actor=pr.auth_user_id and st.cohort=workspace_id
 where pr.organization_id=org and pr.status='active' and pr.auth_user_id is not null),'[]'),
 'subjects',(select jsonb_agg(jsonb_build_object('id',id,'name',name) order by order_index,name) from public.subjects where organization_id=org and status='published'),
 'books',(select jsonb_agg(jsonb_build_object('id',b.id,'title',b.title,'subject',b.subject,'stage',b.stage,'rev',b.rev,'course',c.id,'count',jsonb_array_length(b.items)) order by b.title)
 from private.kv3_23_books b left join public.courses c on c.book_id=b.id and c.organization_id=org where b.cohort=workspace_id),
 'enrollments',coalesce((select jsonb_agg(jsonb_build_object('user',user_id,'course',course_id,'status',status)) from public.course_enrollments where organization_id=org),'[]'),
 'grants',coalesce((select jsonb_agg(jsonb_build_object('user',g.user_id,'resource',g.resource_id,'until',g.ends_at)) from private.kv3_resource_grants g join public.lesson_resources r on r.id=g.resource_id where r.organization_id=org and g.revoked_at is null and g.ends_at>now()),'[]'),
 'history',coalesce((select jsonb_agg(x order by x.at desc) from (
 select z.*,pr.full_name as name from (
 select h.at,h.actor,h.action,h.label,h.before_data as old,h.after_data as next from private.kv3_28_log h
 union all select h.at,h.actor,h.action,h.label,null,null from private.kv3_invite_log h where h.organization_id=org
 union all select l.at,l.actor,'équipe · '||l.stage,b.title||' · v'||l.rev,null,null from private.kv3_23_log l join private.kv3_23_books b on b.id=l.book and b.cohort=workspace_id
 ) z left join public.profiles pr on pr.auth_user_id=z.actor and pr.organization_id=org order by z.at desc limit 100)x),'[]'));
 end if;
 if op='nodes' then
 if not exists(select from private.kv3_23_books where id=bid and cohort=workspace_id) then raise exception 'Livre inaccessible';end if;
 return private.kv3_28_nodes(bid);end if;
 if op in('role','staff','enroll','grant','revoke') then
 select full_name into strict label from public.profiles where auth_user_id=uid and organization_id=org and status='active' for update;
 if op in('role','staff') then
 if uid=a or exists(select from public.organization_memberships where user_id=uid and organization_id=org and role in('admin','owner')) then raise exception 'Compte protégé' using errcode='42501';end if;
 if state is null or state not in('active','suspended') then raise exception 'État invalide';end if;
 if op='role' then
 if role_name is null or role_name not in('learner','parent','teacher') then raise exception 'Rôle protégé' using errcode='42501';end if;
 select jsonb_build_object('role',role,'status',status) into old from public.organization_memberships where organization_id=org and user_id=uid and role=role_name;
 if old is null and (state<>'active' or role_name='teacher' or exists(select from private.kv3_23_staff where actor=uid) or
 (role_name='parent' and not exists(select from public.family_relationships where organization_id=org and parent_user_id=uid and status='active'))) then raise exception 'Affectation préalable requise';end if;
 insert into public.organization_memberships(organization_id,user_id,role,status,invited_by) values(org,uid,role_name,state,a)
 on conflict(organization_id,user_id,role) do update set status=excluded.status,updated_at=now();
 if role_name='learner' and state='suspended' then
 update private.kv3_resource_grants g set revoked_at=now() from public.lesson_resources r
 where g.resource_id=r.id and r.organization_id=org and g.user_id=uid and g.revoked_at is null;
 end if;
 val:=jsonb_build_object('role',role_name,'status',state);
 else
 select jsonb_build_object('staff',kind,'active',active) into strict old from private.kv3_23_staff where actor=uid and cohort=workspace_id and kind='assistant';
 update private.kv3_23_staff set active=state='active' where actor=uid and cohort=workspace_id and kind='assistant';
 val:=jsonb_build_object('staff','assistant','active',state='active');end if;
 target_id:=uid;
 else
 if op<>'revoke' and not exists(select from public.organization_memberships where user_id=uid and organization_id=org and role='learner' and status='active') then raise exception 'Élève actif requis';end if;
 if op='enroll' then
 select label||' · '||c.title into strict label from public.courses c where c.id=target_id and c.organization_id=org and c.status='published';
 if state is null or state not in('active','suspended') then raise exception 'État invalide';end if;
 select to_jsonb(status) into old from public.course_enrollments where organization_id=org and user_id=uid and course_id=target_id;
 if old='"completed"'::jsonb or (old is null and state='suspended') then raise exception 'Inscription indisponible';end if;
 insert into public.course_enrollments(organization_id,course_id,user_id,status,enrolled_by) values(org,target_id,uid,state,a)
 on conflict(course_id,user_id) do update set status=excluded.status where public.course_enrollments.organization_id=org;
 val:=to_jsonb(state);
 else
 select label||' · '||r.title into strict label from public.lesson_resources r where r.id=target_id and r.organization_id=org and (op='revoke' or (r.access_tier='premium' and r.distribution_authorized and r.status='active' and r.correction_activity_id is null)) for update;
 select jsonb_build_object('until',ends_at,'revoked',revoked_at) into old from private.kv3_resource_grants where user_id=uid and resource_id=target_id;
 if op='grant' then
 if coalesce(p->>'days','') not in('1','7','30') then raise exception 'Durée invalide';end if;
 insert into private.kv3_resource_grants(resource_id,user_id,starts_at,ends_at,revoked_at) values(target_id,uid,now(),now()+make_interval(days=>(p->>'days')::int),null)
 on conflict(resource_id,user_id) do update set starts_at=excluded.starts_at,ends_at=excluded.ends_at,revoked_at=null;
 else update private.kv3_resource_grants set revoked_at=now() where resource_id=target_id and user_id=uid and revoked_at is null;
 if not found then raise exception 'Accès absent';end if;end if;
 select jsonb_build_object('until',ends_at,'revoked',revoked_at) into val from private.kv3_resource_grants where user_id=uid and resource_id=target_id;
 end if;end if;
 elsif op in ('subject','draft') then
 if coalesce(length(title),0) not between 2 and 120 then raise exception 'Titre invalide';end if;
 if op='subject' then
 if target_id is null then
 insert into public.subjects(organization_id,name,slug,status,order_index) select org,title,'v3-'||gen_random_uuid(),'published',coalesce(max(order_index),0)+1 from public.subjects where organization_id=org returning id into target_id;
 else select to_jsonb(name) into strict old from public.subjects where id=target_id and organization_id=org and status='published' for update;
 update public.subjects set name=title,updated_at=now() where id=target_id;end if;
 else
 if not exists(select from public.subjects where id=target_id and organization_id=org and status='published') then raise exception 'Discipline invalide';end if;
 if not exists(select from private.kv3_23_staff st join public.organization_memberships m on m.user_id=st.actor and m.organization_id=org and m.role='teacher' and m.status='active' where st.actor=uid and st.cohort=workspace_id and st.active and st.kind='teacher') then raise exception 'Professeur actif requis';end if;
 insert into private.kv3_23_books(id,cohort,subject,title) values(gen_random_uuid(),workspace_id,target_id,title) returning id into target_id;
 insert into private.kv3_23_scope(actor,book) values(uid,target_id);
 end if;
 label:=title;val:=jsonb_build_object('title',title,'teacher',uid);
 elsif op in('propose','approve','reject','withdraw') then
 if op<>'propose' then
 select * into strict req from private.kv3_28_queue where id=target_id for update;
 bid:=req.book;
 if op in('approve','reject') and (not teacher or not private.kv3_23_access(bid::text) or req.author=a or not exists(select from public.courses c where c.book_id=bid and c.organization_id=org and private.can_teach_course(c.id))) then raise exception 'Professeur affecté requis' using errcode='42501';end if;
 end if;
 select * into strict w from private.kv3_23_books where id=bid and cohort=workspace_id for update;
 label:=w.title;
 if op in('reject','withdraw') then
 if op='reject' and coalesce(length(btrim(p->>'reason')),0) not between 2 and 500 then raise exception 'Motif requis';end if;
 old:=req.new_value;val:=jsonb_build_object('reason',p->>'reason');delete from private.kv3_28_queue where id=req.id;
 else
 if w.stage<>'published' or w.rev is distinct from (case when op='propose' then (p->>'rev')::int else req.rev end) then raise exception 'Version modifiée, actualisez';end if;
 if not exists(select from private.kv3_23_scope sc join private.kv3_23_staff st on st.actor=sc.actor and st.cohort=w.cohort
 join public.organization_memberships m on m.user_id=st.actor and m.organization_id=org and m.role='teacher' and m.status='active'
 where sc.book=bid and st.active and st.kind='teacher' and st.actor<>a and op='propose') and op='propose' then raise exception 'Professeur affecté requis';end if;
 nodes:=private.kv3_28_nodes(bid);
 if op='propose' then
 select x into strict n from jsonb_array_elements(nodes) x where x->>'id'=target_id::text and x->>'kind'=p->>'kind';
 if coalesce(length(title),0) not between 2 and 145 or coalesce(length(p->>'summary'),0)>3000 then raise exception 'Titre ou résumé invalide';end if;
 val:=n||jsonb_build_object('title',title);
 if n->>'kind'='session' then val:=val||jsonb_build_object('summary',coalesce(p->>'summary',n->>'summary',''));end if;
 if n->>'kind'='resource' then
 if not (n->>'allowed')::boolean or coalesce(p->>'tier','') not in('free','premium') or (n->>'tier'<>p->>'tier' and p->>'confirmed' is distinct from 'true') then raise exception 'Droits de diffusion à confirmer';end if;
 val:=val||jsonb_build_object('tier',p->>'tier');end if;
 if p->>'swap' is not null then
 select x into strict other from jsonb_array_elements(nodes) x where x->>'id'=p->>'swap' and x->>'kind'=n->>'kind' and x->>'parent'=n->>'parent' and n->>'kind' in('chapter','session') and x->>'id'<>n->>'id';
 val:=val||jsonb_build_object('swap',other);end if;
 if val=n then raise exception 'Aucun changement';end if;
 insert into private.kv3_28_queue(book,rev,author,old_value,new_value) values(bid,w.rev,a,n,val) returning id into target_id;
 old:=n;
 else
 n:=req.old_value; val:=req.new_value;old:=n;other:=val->'swap';title:=val->>'title';k:=n->>'kind';sid:=(n->>'id')::uuid;
 if not exists(select from jsonb_array_elements(nodes) x where x=n) or (other is not null and not exists(select from jsonb_array_elements(nodes) x where x=other)) then raise exception 'Contenu modifié';end if;
 if k='book' then
 update public.books set title=val->>'title',updated_at=now() where id=bid and organization_id=org;
 update public.courses set title=val->>'title',updated_at=now() where book_id=bid and organization_id=org;
 w.title:=title;
 elsif k='chapter' then
 if exists(select from public.chapters c where c.book_id=bid and c.title=val->>'title' and c.id<>sid) then raise exception 'Chapitre déjà présent';end if;
 update public.chapters set title=val->>'title' where id=sid;
 select jsonb_agg(case when x->>'chapter'=n->>'title' then x||jsonb_build_object('chapter',title) else x end order by ord) into w.items from jsonb_array_elements(w.items) with ordinality t(x,ord);
 elsif k='session' then
 update public.sessions set title=val->>'title',summary=val->>'summary' where id=sid;
 update public.lessons set title=val->>'title',summary=val->>'summary',updated_at=now() where id=(select lesson_id from public.sessions where id=sid) and (select count(*) from public.sessions where lesson_id=(select lesson_id from public.sessions where id=sid))=1;
 select jsonb_agg(case when x->>'id'=sid::text then x||jsonb_build_object('title',title,'summary',val->>'summary') else x end order by ord) into w.items from jsonb_array_elements(w.items) with ordinality t(x,ord);
 elsif k='resource' then
 update public.lesson_resources set title=val->>'title',access_tier=val->>'tier',updated_at=now() where id=sid and organization_id=org and distribution_authorized and status='active' and correction_activity_id is null;
 if not found then raise exception 'Ressource retirée';end if;
 if val->>'tier'<>n->>'tier' then update private.kv3_resource_grants set revoked_at=now() where resource_id=sid and revoked_at is null;end if;
 end if;
 if other is not null then
 dest:=(other->>'id')::uuid;prev:=(n->>'pos')::int;nxt:=(other->>'pos')::int;
 if k='chapter' then
 update public.chapters set order_index=(select max(order_index)+1 from public.chapters where book_id=bid) where id=sid;
 update public.chapters set order_index=prev where id=dest;update public.chapters set order_index=nxt where id=sid;
 else
 if prev=nxt or (select count(*) from public.sessions where lesson_id in(select lesson_id from public.sessions where id in(sid,dest)))<>2 then raise exception 'Ordre ambigu';end if;
 update public.lessons set order_index=case when id=(select lesson_id from public.sessions where id=sid) then nxt else prev end where id in(select lesson_id from public.sessions where id in(sid,dest));
 end if;
 select jsonb_agg(x order by c.order_index,l.order_index,s.order_index,ord) into details from jsonb_array_elements(w.items) with ordinality t(x,ord)
 join public.sessions s on s.id=(x->>'id')::uuid join public.lessons l on l.id=s.lesson_id join public.chapters c on c.id=l.chapter_id and c.book_id=bid;
 if jsonb_array_length(details) is distinct from jsonb_array_length(w.items) then raise exception 'Séances incohérentes';end if;w.items:=details;
 end if;
 update private.kv3_23_books set items=w.items,title=w.title,rev=w.rev+1,live=w.rev+1 where id=bid;
 delete from private.kv3_28_queue where id=req.id;
 end if;end if;
 else raise exception 'Action refusée' using errcode='42501';end if;
 insert into private.kv3_28_log(actor,action,target,label,before_data,after_data) values(a,op,target_id,label,old,val);
 return jsonb_build_object('ok',true,'id',target_id);
end$function$;
revoke all on function private.kv3_28_admin(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_28_admin(text,jsonb) to authenticated;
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
$function$;
CREATE OR REPLACE FUNCTION private.guard_profile_media_progress()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.actor_user_id is distinct from auth.uid() or not private.can_act_as_profile(new.profile_id) then raise exception 'Profile access denied.' using errcode='42501';end if;
 if not exists(select from public.profiles p where p.id=new.profile_id and p.organization_id=new.organization_id and p.status='active')
 or not exists(select from public.majliss_recordings r where r.id=new.recording_id and r.organization_id=new.organization_id and private.kv3_25_public_recording(r.id)) then
 raise exception 'Media progress organization or recording is invalid.' using errcode='23514';end if;
 if tg_op='UPDATE' and (new.organization_id is distinct from old.organization_id or new.profile_id is distinct from old.profile_id or new.recording_id is distinct from old.recording_id) then raise exception 'Media progress identity fields are immutable.' using errcode='42501';end if;
 if new.duration_seconds is not null then new.position_seconds:=least(new.duration_seconds,new.position_seconds);end if;
 new.last_played_at:=now();
 return new;
end$function$;
CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(p_quiz_id uuid, p_answers jsonb, p_profile_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(attempt_id uuid, score numeric)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_profile_id uuid;
  v_quiz public.quizzes%ROWTYPE;
  v_attempt_id uuid;
  v_attempt_number integer;
  v_score numeric(5,2);
  v_question_count integer;
  v_answer_count integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_profile_id IS NULL THEN
    SELECT profile.id INTO STRICT v_profile_id
    FROM public.profiles AS profile
    WHERE profile.auth_user_id = v_user_id;
  ELSE
    v_profile_id := p_profile_id;
  END IF;

  IF NOT private.can_act_as_profile(v_profile_id) THEN
    RAISE EXCEPTION 'Profile access denied' USING ERRCODE = '42501';
  END IF;

  IF jsonb_typeof(p_answers) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Answers must be an array' USING ERRCODE = '22023';
  END IF;

  IF private.kv3_26_registered(p_quiz_id) THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('qa26-profile:'||v_profile_id::text,0));
  END IF;

  SELECT * INTO v_quiz
  FROM public.quizzes
  WHERE id = p_quiz_id
  FOR UPDATE;

  IF NOT FOUND
    OR v_quiz.status <> 'published'
    OR (CASE WHEN private.kv3_26_registered(p_quiz_id) THEN NOT coalesce(private.kv3_26_profile(v_profile_id,v_quiz.organization_id) AND private.kv3_26_available(p_quiz_id),false) ELSE NOT private.can_profile_access_lesson(v_profile_id,v_quiz.lesson_id) END)
    OR NOT EXISTS (
      SELECT 1 FROM public.profiles AS profile
      WHERE profile.id = v_profile_id
        AND profile.organization_id = v_quiz.organization_id
    )
  THEN
    RAISE EXCEPTION 'Quiz unavailable' USING ERRCODE = '42501';
  END IF;

  IF private.kv3_26_registered(p_quiz_id) THEN PERFORM private.kv3_26_validate_answers(p_quiz_id,p_answers); END IF;

  SELECT count(*) INTO v_question_count
  FROM public.quiz_questions
  WHERE quiz_id = p_quiz_id;

  SELECT count(DISTINCT (answer->>'question_id')::uuid) INTO v_answer_count
  FROM jsonb_array_elements(p_answers) AS answer;

  IF v_question_count = 0 OR v_answer_count <> v_question_count OR jsonb_array_length(p_answers) <> v_question_count THEN
    RAISE EXCEPTION 'Every quiz question must have exactly one answer' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM jsonb_array_elements(p_answers) AS answer
    LEFT JOIN public.quiz_questions AS question
      ON question.id = (answer->>'question_id')::uuid
     AND question.quiz_id = p_quiz_id
    WHERE question.id IS NULL
      OR jsonb_typeof(answer->'selected_option_ids') <> 'array'
      OR EXISTS (
        SELECT 1
        FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
        LEFT JOIN public.quiz_options AS option
          ON option.id = selected.option_id::uuid
         AND option.question_id = question.id
        WHERE option.id IS NULL
      )
  ) THEN
    RAISE EXCEPTION 'Invalid quiz answer' USING ERRCODE = '22023';
  END IF;

  SELECT coalesce(max(attempt_number), 0) + 1 INTO v_attempt_number
  FROM public.quiz_attempts
  WHERE quiz_id = p_quiz_id AND profile_id = v_profile_id;

  IF v_quiz.max_attempts IS NOT NULL AND v_attempt_number > v_quiz.max_attempts THEN
    RAISE EXCEPTION 'Maximum attempts reached' USING ERRCODE = '22023';
  END IF;

  SELECT round(
    100 * coalesce(sum(
      CASE WHEN ARRAY(
        SELECT key.option_id
        FROM public.quiz_option_keys AS key
        JOIN public.quiz_options AS option ON option.id = key.option_id
        WHERE option.question_id = question.id AND key.is_correct
        ORDER BY key.option_id
      ) = ARRAY(
        SELECT selected.option_id::uuid
        FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
        ORDER BY selected.option_id::uuid
      ) THEN question.points ELSE 0 END
    ), 0) / greatest(sum(question.points), 1), 2
  ) INTO v_score
  FROM public.quiz_questions AS question
  JOIN jsonb_array_elements(p_answers) AS answer
    ON (answer->>'question_id')::uuid = question.id
  WHERE question.quiz_id = p_quiz_id;

  INSERT INTO public.quiz_attempts (
    organization_id, quiz_id, user_id, profile_id, status, score,
    submitted_at, graded_at, attempt_number
  ) VALUES (
    v_quiz.organization_id, p_quiz_id, v_user_id, v_profile_id, 'graded', v_score,
    now(), now(), v_attempt_number
  ) RETURNING id INTO v_attempt_id;

  INSERT INTO public.quiz_answers (
    organization_id, attempt_id, question_id, selected_option_ids,
    is_correct, points_awarded
  )
  SELECT
    v_quiz.organization_id, v_attempt_id, question.id,
    ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
    ),
    ARRAY(
      SELECT key.option_id
      FROM public.quiz_option_keys AS key
      JOIN public.quiz_options AS option ON option.id = key.option_id
      WHERE option.question_id = question.id AND key.is_correct
      ORDER BY key.option_id
    ) = ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
      ORDER BY selected.option_id::uuid
    ),
    CASE WHEN ARRAY(
      SELECT key.option_id
      FROM public.quiz_option_keys AS key
      JOIN public.quiz_options AS option ON option.id = key.option_id
      WHERE option.question_id = question.id AND key.is_correct
      ORDER BY key.option_id
    ) = ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
      ORDER BY selected.option_id::uuid
    ) THEN question.points ELSE 0 END
  FROM public.quiz_questions AS question
  JOIN jsonb_array_elements(p_answers) AS answer
    ON (answer->>'question_id')::uuid = question.id
  WHERE question.quiz_id = p_quiz_id;

  IF NOT private.kv3_26_registered(p_quiz_id) THEN
  UPDATE public.progress
  SET status = 'completed', completed_at = now()
  WHERE organization_id = v_quiz.organization_id
    AND user_id = v_profile_id
    AND lesson_id = v_quiz.lesson_id;

  IF NOT FOUND THEN
    INSERT INTO public.progress (organization_id, user_id, lesson_id, status, completed_at)
    VALUES (v_quiz.organization_id, v_profile_id, v_quiz.lesson_id, 'completed', now());
  END IF;

  END IF;

  RETURN QUERY SELECT v_attempt_id, v_score;
END;
$function$;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa26_catalog(p_session uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'title',q.title,'description',q.description,'questions',
 coalesce((select jsonb_agg(private.kv3_26_question_json(k.id) order by k.order_index) from public.quiz_questions k where k.quiz_id=q.id),'[]'::jsonb)) order by a.order_index),'[]'::jsonb)
 from public.quizzes q join public.activities a on a.id=q.activity_id where a.session_id=p_session and private.kv3_26_available(q.id)
$function$;
revoke all on function private.kv3_rpc_qa26_catalog(uuid) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa26_catalog(uuid) to anon,authenticated;
create or replace function public.qa26_catalog(p_session uuid) returns jsonb language sql security invoker set search_path='' return private.kv3_rpc_qa26_catalog(p_session);
revoke all on function public.qa26_catalog(uuid) from public,anon,authenticated;
grant execute on function public.qa26_catalog(uuid) to anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa26_review_answer(p_profile uuid, p_question uuid, p_option uuid, p_request uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org uuid; qid uuid; k text; answer jsonb; old private.kv3_26_review_events; next_state private.kv3_26_review_state;
begin
 select q.organization_id,q.quiz_id,m.concept into org,qid,k from public.quiz_questions q join private.kv3_26_questions m on m.question_id=q.id where q.id=p_question;
 if p_request is null or not coalesce(private.kv3_26_profile(p_profile,org),false) or not private.kv3_26_available(qid) then raise exception 'Révision inaccessible' using errcode='42501';end if;
 if not exists(select from private.kv3_26_review_state where profile_id=p_profile and concept=k) then raise exception 'Révision inaccessible' using errcode='42501';end if;
 answer:=private.kv3_26_feedback(p_question,p_option);
 if answer is null then raise exception 'Option invalide' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(p_profile::text||p_request::text,0));
 perform pg_advisory_xact_lock(hashtextextended('qa26-profile:'||p_profile::text,0));
 select * into old from private.kv3_26_review_events where profile_id=p_profile and request_id=p_request;
 if found then
 if old.question_id<>p_question or old.option_id<>p_option then raise exception 'Tentative déjà utilisée' using errcode='22023';end if;
 else
 insert into private.kv3_26_review_events(profile_id,request_id,actor_user_id,question_id,option_id,is_correct) values(p_profile,p_request,auth.uid(),p_question,p_option,(answer->>'is_correct')::boolean);
 perform private.kv3_26_apply_answer(p_profile,p_question,(answer->>'is_correct')::boolean);
 end if;
 select * into strict next_state from private.kv3_26_review_state where profile_id=p_profile and concept=k;
 return answer||jsonb_build_object('due_at',next_state.next_due,'streak',next_state.streak);
end$function$;
revoke all on function private.kv3_rpc_qa26_review_answer(uuid,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa26_review_answer(uuid,uuid,uuid,uuid) to authenticated;
create or replace function public.qa26_review_answer(p_profile uuid, p_question uuid, p_option uuid, p_request uuid) returns jsonb language sql security invoker set search_path='' return private.kv3_rpc_qa26_review_answer(p_profile,p_question,p_option,p_request);
revoke all on function public.qa26_review_answer(uuid,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.qa26_review_answer(uuid,uuid,uuid,uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa26_review_list(p_profile uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org uuid; cards jsonb; recent jsonb; due integer; learnt integer; misses integer;
begin
 select organization_id into org from public.profiles where id=p_profile;
 if not coalesce(private.kv3_26_profile(p_profile,org),false) then raise exception 'Profil inaccessible' using errcode='42501';end if;
 select coalesce(jsonb_agg(jsonb_build_object('question',private.kv3_26_question_json(r.question_id),'concept',r.concept,'streak',r.streak,'attempts',r.attempts,'errors',r.errors,'due_at',r.next_due,'due',r.next_due<=now(),'session_id',s.id,'session_title',s.title) order by (r.next_due<=now()) desc,r.next_due,r.concept),'[]'::jsonb),
 count(*) filter(where r.next_due<=now()),count(*) filter(where r.streak>=3),coalesce(sum(r.errors),0)
 into cards,due,learnt,misses from private.kv3_26_review_state r join public.quiz_questions qq on qq.id=r.question_id join public.quizzes q on q.id=qq.quiz_id join public.activities a on a.id=q.activity_id join public.sessions s on s.id=a.session_id
 where r.profile_id=p_profile and q.organization_id=org and private.kv3_26_available(q.id);
 select coalesce(jsonb_agg(x order by x.submitted_at desc),'[]'::jsonb) into recent from (
 select t.id,t.score,t.submitted_at,s.id as session_id,s.title as session_title from public.quiz_attempts t join public.quizzes q on q.id=t.quiz_id join public.activities a on a.id=q.activity_id join public.sessions s on s.id=a.session_id
 where t.profile_id=p_profile and t.organization_id=org and t.status='graded' and private.kv3_26_available(q.id) order by t.submitted_at desc limit 12) x;
 return jsonb_build_object('cards',cards,'due',due,'consolidated',learnt,'errors',misses,'recent',recent);
end$function$;
revoke all on function private.kv3_rpc_qa26_review_list(uuid) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa26_review_list(uuid) to authenticated;
create or replace function public.qa26_review_list(p_profile uuid) returns jsonb language sql security invoker set search_path='' return private.kv3_rpc_qa26_review_list(p_profile);
revoke all on function public.qa26_review_list(uuid) from public,anon,authenticated;
grant execute on function public.qa26_review_list(uuid) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa26_submit(p_quiz uuid, p_answers jsonb, p_profile uuid DEFAULT NULL::uuid, p_request uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org uuid; aid uuid; result jsonb; sc numeric; fingerprint text; old private.kv3_26_submissions;
begin
 perform private.kv3_26_validate_answers(p_quiz,p_answers);
 select organization_id into strict org from public.quizzes where id=p_quiz;
 if p_profile is not null then
 if not private.kv3_26_profile(p_profile,org) or p_request is null then raise exception 'Profil inaccessible' using errcode='42501';end if;
 fingerprint:=md5(p_answers::text);
 perform pg_advisory_xact_lock(hashtextextended(p_profile::text||p_request::text,0));
 select * into old from private.kv3_26_submissions where profile_id=p_profile and request_id=p_request;
 if found then
 if old.quiz_id<>p_quiz or old.answer_fingerprint<>fingerprint then raise exception 'Tentative déjà utilisée' using errcode='22023';end if;
 aid:=old.attempt_id;select score into sc from public.quiz_attempts where id=aid;
 else
 select t.attempt_id,t.score into strict aid,sc from public.submit_quiz_attempt(p_quiz,p_answers,p_profile) t;
 insert into private.kv3_26_submissions values(p_profile,p_request,p_quiz,fingerprint,aid);
 end if;
 end if;
 select jsonb_agg(private.kv3_26_feedback(q.id,(x->'selected_option_ids'->>0)::uuid) order by q.order_index),
 round(100.0*sum(case when k.is_correct then q.points else 0 end)/greatest(sum(q.points),1),2)
 into result,sc from jsonb_array_elements(p_answers) x join public.quiz_questions q on q.id=(x->>'question_id')::uuid
 join public.quiz_option_keys k on k.option_id=(x->'selected_option_ids'->>0)::uuid;
 return jsonb_build_object('score',sc,'attempt_id',aid,'saved',p_profile is not null,'feedback',result);
end$function$;
revoke all on function private.kv3_rpc_qa26_submit(uuid,jsonb,uuid,uuid) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa26_submit(uuid,jsonb,uuid,uuid) to anon,authenticated;
create or replace function public.qa26_submit(p_quiz uuid, p_answers jsonb, p_profile uuid DEFAULT NULL::uuid, p_request uuid DEFAULT NULL::uuid) returns jsonb language sql security invoker set search_path='' return private.kv3_rpc_qa26_submit(p_quiz,p_answers,p_profile,p_request);
revoke all on function public.qa26_submit(uuid,jsonb,uuid,uuid) from public,anon,authenticated;
grant execute on function public.qa26_submit(uuid,jsonb,uuid,uuid) to anon,authenticated;
CREATE OR REPLACE FUNCTION public.qa27_center(p_action text DEFAULT 'list'::text, p_payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
 select private.kv3_27_rpc(p_action,p_payload)
$function$;
revoke all on function public.qa27_center(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa27_center(text,jsonb) to authenticated;
CREATE OR REPLACE FUNCTION public.qa28_admin(op text DEFAULT 'list'::text, p jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$select private.kv3_28_admin(op,p)$function$;
revoke all on function public.qa28_admin(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa28_admin(text,jsonb) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa_classes_v3(op text DEFAULT 'list'::text, p jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 actor uuid:=auth.uid(); staff boolean:=coalesce((private.kv3_23_member()).kind='teacher',false);
 g uuid:=(p->>'group')::uuid; l uuid:=(p->>'learner')::uuid; sid uuid:=(p->>'lesson')::uuid;
 me uuid; target public.cohorts; meet public.live_sessions; data jsonb; v_file text:=p->>'path';
 title text:=btrim(p->>'title'); link text:=nullif(btrim(p->>'link'),''); dt timestamptz:=(p->>'start')::timestamptz;
 minutes integer:=(p->>'minutes')::integer; person uuid; extra uuid; code text;
 course uuid:=(p->>'course')::uuid; adult boolean:=false;
begin
 if actor is null then raise exception 'Connexion requise';end if;
 if not staff then
 select lp.id into me from public.learner_profiles lp where private.kv3_24_family(lp.id)
 and (p->>'profile' is null or lp.profile_id=(p->>'profile')::uuid) order by (lp.user_id=actor) desc limit 1;
 if me is null then raise exception 'Profil élève requis';end if;
 l:=me;
 select coalesce(lp.birth_date<=current_date-interval '18 years',false)
 into adult from public.learner_profiles lp join public.profiles pr on pr.id=lp.profile_id where lp.id=me and pr.organization_id=org;
 end if;
 if op='list' then
 select jsonb_build_object('teacher',staff,'me',me,
 'courses',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.title) order by c.title)
 from public.courses c where c.organization_id=org and c.status='published' and c.access_scope='organization' and private.can_teach_course(c.id)),'[]') else '[]'::jsonb end,
 'pending',coalesce((select jsonb_agg(c.name) from private.kv3_24_requests r join public.cohorts c on c.id=r.group_id where r.learner=me),'[]'),
 'pool',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from public.learner_profiles lp where lp.status='active' and exists(select from public.learner_cohort_memberships lm where lm.learner_id=lp.id and lm.status='active' and private.kv3_24_teacher(lm.cohort_id))),'[]') else '[]'::jsonb end,
 'groups',coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.name,'pilot',q.pilot,'active',c.status='active',
 'courses',coalesce((select jsonb_agg(jsonb_build_object('id',cr.id,'name',cr.title) order by cr.title) from public.course_cohorts cc join public.courses cr on cr.id=cc.course_id where cc.cohort_id=c.id and cc.organization_id=org),'[]'),
 'code',case when staff then q.invite end,
 'requests',case when staff then coalesce((select jsonb_agg(jsonb_build_object('id',lp.id,'name',lp.full_name)) from private.kv3_24_requests r join public.learner_profiles lp on lp.id=r.learner where r.group_id=c.id),'[]') else '[]'::jsonb end,
 'members',coalesce((select jsonb_agg(jsonb_build_object('name',lp.full_name,'id',lp.id) order by lp.full_name) from public.learner_cohort_memberships lm join public.learner_profiles lp on lp.id=lm.learner_id where lm.cohort_id=c.id and lm.status='active' and (staff or lp.id=me)),'[]'),
 'lessons',coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'title',s.title,'start',s.starts_at,'end',s.ends_at,'status',s.status,'task',x.task,
 'link',case when staff and s.status in ('scheduled','live','rescheduled') then x.room_url end,
 'hasLink',x.room_url is not null,
 'directAllowed',staff or adult,
 'replay',case when (staff or adult) and c.status='active' and s.recording_status='ready' and s.status='completed' then x.replay_private end,
 'roll',coalesce((select jsonb_agg(jsonb_build_object('learner',lm.learner_id,'status',a.status,'absence',r.id is not null,
 'work',coalesce((select jsonb_agg(jsonb_build_object('id',v.id,'path',v.path,'reply',v.correction,'date',v.sent_at) order by v.sent_at desc)
 from private.kv3_24_voice v where v.learner=lm.learner_id and v.lesson=s.id),'[]')))
 from public.learner_cohort_memberships lm left join public.session_attendance a on a.live_session_id=s.id and a.learner_id=lm.learner_id
 left join public.session_absence_reports r on r.live_session_id=s.id and r.learner_id=lm.learner_id
 where lm.cohort_id=c.id and lm.status='active' and (staff or lm.learner_id=me)),'[]'))
 order by s.starts_at) from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id where s.cohort_id=c.id and s.organization_id=org),'[]'))
 order by c.created_at desc) from public.cohorts c join private.kv3_24_groups q on q.id=c.id where c.organization_id=org and
 ((staff and private.kv3_24_teacher(c.id)) or exists(select from public.learner_cohort_memberships lm where lm.cohort_id=c.id and lm.status='active' and lm.learner_id=me))),'[]')) into data;
 return data;
 end if;
 if op='create' and staff then
 if title is null or length(title) not between 2 and 100 then raise exception 'Nom de classe invalide';end if;
 if not exists(select from public.courses c where c.id=course and c.organization_id=org and c.status='published' and c.access_scope='organization' and private.can_teach_course(c.id)) then raise exception 'Cours non attribué';end if;
 select id into strict person from public.profiles where auth_user_id=actor and organization_id=org and status='active';
 insert into public.cohorts(name,teacher_id,organization_id,status,is_public,enrollment_status,timezone)
 values(title,person,org,'active',false,'closed','Europe/Paris') returning id into g;
 insert into private.kv3_24_groups(id) values(g);
 insert into public.course_cohorts(organization_id,course_id,cohort_id,assigned_by) values(org,course,g,actor);
 return jsonb_build_object('id',g);
 elsif op='request' and not staff then
 select q.id into strict g from private.kv3_24_groups q join public.cohorts c on c.id=q.id where c.organization_id=org and q.invite=upper(trim(p->>'code')) and c.status='active' and not q.pilot for update of c;
 if exists(select from public.learner_cohort_memberships where cohort_id=g and learner_id=me and status='active') then raise exception 'Inscription déjà active';end if;
 insert into private.kv3_24_requests values(g,me,actor) on conflict do nothing;
 return '{}';
 end if;
 select c.* into strict target from public.cohorts c join private.kv3_24_groups q on q.id=c.id where c.id=g and c.organization_id=org for update of c;
 if staff and not private.kv3_24_teacher(g) then raise exception 'Classe non attribuée';end if;
 if not staff and not exists(select from public.learner_cohort_memberships where cohort_id=g and learner_id=me and status='active') then raise exception 'Inscription requise';end if;
 if staff and op in ('archive','restore','rename','rotate','admit','reject','remove') then
 if exists(select from private.kv3_24_groups where id=g and pilot) then raise exception 'Classe pilote protégée';end if;
 if op='archive' then
 if exists(select from public.live_sessions where cohort_id=g and status in ('scheduled','live','rescheduled')) then raise exception 'Clôturez ou annulez les séances prévues';end if;
 update public.cohorts set status='archived' where id=g;
 elsif op='restore' then update public.cohorts set status='active' where id=g;
 elsif target.status<>'active' then raise exception 'Classe archivée';
 elsif op='rename' and length(title) between 2 and 100 then update public.cohorts set name=title where id=g;
 elsif op='rotate' then update private.kv3_24_groups set invite=upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)) where id=g;
 elsif op='remove' then update public.learner_cohort_memberships set status='suspended' where cohort_id=g and learner_id=l;
 elsif op in ('admit','reject') then
 if op='admit' then
 if not exists(select from private.kv3_24_requests where group_id=g and learner=l) and not exists(select from public.learner_cohort_memberships lm where lm.learner_id=l and lm.status='active' and private.kv3_24_teacher(lm.cohort_id)) then raise exception 'Élève non attribué';end if;
 select profile_id into strict person from public.learner_profiles where id=l and status='active' and organization_id=org;
 insert into public.learner_cohort_memberships(organization_id,cohort_id,learner_id,profile_id,status,created_by) values(org,g,l,person,'active',actor)
 on conflict (cohort_id,learner_id) do update set status='active',joined_at=now();
 end if;
 delete from private.kv3_24_requests where group_id=g and learner=l;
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
 if target.status is distinct from 'active' then raise exception 'Classe archivée';end if;
 if not staff and not coalesce(adult,false) then raise exception 'Accès direct réservé aux adultes identifiés. Contactez le professeur.';end if;
 select x.room_url into link from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id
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
 insert into private.kv3_24_lessons(id,task,room_url) values(sid,nullif(trim(p->>'task'),''),link);
 else
 update public.live_sessions s set starts_at=dt,ends_at=dt+make_interval(mins=>minutes),status='rescheduled',join_url=null,change_reason='Modification du planning',
 provider=case when link like 'https://meet.google.com/%' then 'google_meet' when link like '%zoom.us/%' then 'zoom' else 'other' end
 where s.id=sid and s.cohort_id=g and s.host_user_id=actor and s.status in ('scheduled','rescheduled') and exists(select from private.kv3_24_lessons x where x.id=sid);
 if not found then raise exception 'Report indisponible';end if;
 update private.kv3_24_lessons set room_url=link where id=sid;
 end if;
 return jsonb_build_object('id',sid);
 end if;
 select s.* into strict meet from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id where s.cohort_id=g and s.id=sid and s.status<>'cancelled' for update of s;
 if staff and op='cancel' and meet.status<>'completed' then
 update public.live_sessions set status='cancelled',change_reason='Annulation du cours' where id=sid;
 elsif staff and op='finish' and meet.starts_at<=now() then
 update public.live_sessions set status='completed' where id=sid;
 elsif staff and op='replay' and meet.status='completed' and (link is null or (p->>'rights'='true' and link ~ '^https://(youtu[.]be|([a-z0-9-]+[.])?youtube[.]com|drive[.]google[.]com|vimeo[.]com|([a-z0-9-]+[.])?zoom[.]us)/[^[:space:]]+$')) then
 update public.live_sessions set recording_status=case when link is null then 'not_requested' else 'ready' end,replay_url=null where id=sid;
 update private.kv3_24_lessons set replay_private=link where id=sid;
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
 and private.kv3_24_audio(o.name,true) and split_part(o.name,'/',2)=sid::text and split_part(o.name,'/',3)=l::text
 and split_part(o.name,'/',4)=case when staff then 'reply' else 'work' end
 and (metadata->>'size')::bigint between 1 and 26214400 and metadata->>'mimetype' like 'audio/%') then raise exception 'Audio non vérifié';end if;
 if staff then
 update private.kv3_24_voice set correction=v_file,corrected_by=actor,corrected_at=now()
 where id=(p->>'attempt')::uuid and lesson=sid and learner=l and (correction is null or correction=v_file);
 if not found then raise exception 'Correction déjà enregistrée ou devoir introuvable';end if;
 else
 insert into private.kv3_24_voice(lesson,learner,path,sender) values(sid,l,v_file,actor) on conflict(path) do nothing;
 end if;
 else raise exception 'Action non autorisée ou séance indisponible';end if;
 return '{}';
end$function$;
revoke all on function private.kv3_rpc_qa_classes_v3(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa_classes_v3(text,jsonb) to authenticated;
create or replace function public.qa_classes_v3(op text DEFAULT 'list'::text, p jsonb DEFAULT '{}'::jsonb) returns jsonb language sql security invoker set search_path='' as $$ select private.kv3_rpc_qa_classes_v3(op,p) $$;
revoke all on function public.qa_classes_v3(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa_classes_v3(text,jsonb) to authenticated;
CREATE OR REPLACE FUNCTION private.kv3_rpc_qa_team_v3(op text DEFAULT 'list'::text, payload jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare m private.kv3_23_staff:=private.kv3_23_member();w private.kv3_23_books;
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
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
 and private.kv3_242_class_scope(p.profile_id,l.course_id) and private.can_validate_profile_session(p.profile_id,s.id);
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'title',s.title,'name',lp.full_name,'items',
 (select jsonb_agg(jsonb_build_object('body',ms.body,'staff',ms.sender_user_id=c.teacher_user_id) order by ms.created_at) from public.pedagogical_messages ms where ms.conversation_id=c.id)) order by c.last_message_at desc),'[]') into questions
 from public.pedagogical_conversations c join public.learner_profiles lp on lp.id=c.learner_id
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.status='open' and c.organization_id=org and c.teacher_user_id=m.actor and private.kv3_242_class_scope(lp.profile_id,l.course_id);
 end if;
 return jsonb_build_object('actor',m.actor,'role',m.kind,'publisher',m.publisher,'questions',questions,'checks',checks,
 'subjects',(select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name) order by s.name) from public.subjects s where s.organization_id=org and s.status='published'),
 'books',coalesce((select jsonb_agg(to_jsonb(b) order by b.title) from private.kv3_23_books b where private.kv3_23_access(b.id::text)),'[]'));
 end if;
 if op='validate' and m.kind='teacher' then
 update public.profile_session_progress p set status='validated' from public.sessions s, public.lessons l,public.chapters ch
 where p.id=(payload->>'id')::uuid and p.organization_id=org and p.session_id=s.id and s.lesson_id=l.id and l.chapter_id=ch.id
 and p.status='completed' and s.requires_validation and s.status='published' and s.version=(payload->>'version')::integer
 and private.kv3_242_class_scope(p.profile_id,l.course_id) and private.can_validate_profile_session(p.profile_id,s.id);
 if not found then raise exception 'Validation indisponible'; end if;return '{}';
 elsif op='reply' and m.kind='teacher' then
 select c.id into thread from public.pedagogical_conversations c
 join public.sessions s on right(c.subject,38)='['||s.id::text||']'
 join public.lessons l on l.id=s.lesson_id join public.chapters ch on ch.id=l.chapter_id
 where c.id=(payload->>'id')::uuid and c.status='open' and c.organization_id=org and c.teacher_user_id=m.actor
 and exists(select from public.learner_profiles lp where lp.id=c.learner_id and private.kv3_242_class_scope(lp.profile_id,l.course_id)) for update of c;
 if thread is null then raise exception 'Conversation indisponible';end if;
 insert into public.pedagogical_messages(organization_id,conversation_id,sender_user_id,body) values(org,thread,m.actor,msg);
 return '{}';
 elsif op='create' and m.kind='teacher' then
 insert into private.kv3_23_books(id,cohort,subject,title)
 select gen_random_uuid(),m.cohort,s.id,trim(payload->>'title') from public.subjects s where s.id=(payload->>'subject')::uuid and s.organization_id=org and s.status='published' returning * into strict w;
 insert into private.kv3_23_scope select a.actor,w.id from private.kv3_23_staff a where a.cohort=m.cohort and a.active and (a.actor=m.actor or (a.kind='assistant' and payload->>'share'='true'));
 else
 if not private.kv3_23_access(payload->>'book') then raise exception 'Livre non attribué'; end if;
 select * into strict w from private.kv3_23_books b where b.id=(payload->>'book')::uuid for update;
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
 elsif op='submit' and w.stage='draft' then perform private.kv3_23_check(w);w.stage:='review';
 elsif op='return' and w.stage='review' and m.kind='teacher' and length(msg) between 2 and 1000 then w.stage:='changes';w.reason:=msg;
 elsif op='approve' and w.stage='review' and m.kind='teacher' then perform private.kv3_23_check(w);w.stage:='approved';
 elsif op='publish' and w.stage='approved' and m.kind='teacher' and m.publisher and payload->>'rights'='true' and payload->>'confirm'='true' then
 perform private.kv3_23_publish(w);w.live:=w.rev;w.stage:='published';
 else raise exception 'Action non autorisée ou étape incomplète';end if;
 update private.kv3_23_books set items=w.items,stage=w.stage,rev=w.rev,reason=w.reason,live=w.live where id=w.id;
 end if;
 insert into private.kv3_23_log(book,rev,stage,actor,snapshot,note) values(w.id,w.rev,w.stage,m.actor,w.items,case when w.stage='published' then 'Droits de diffusion gratuite confirmés' else w.reason end);
 return jsonb_build_object('id',w.id,'rev',w.rev,'stage',w.stage);
end$function$;
revoke all on function private.kv3_rpc_qa_team_v3(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_rpc_qa_team_v3(text,jsonb) to authenticated;
create or replace function public.qa_team_v3(op text DEFAULT 'list'::text, payload jsonb DEFAULT '{}'::jsonb) returns jsonb language sql security invoker set search_path='' as $$ select private.kv3_rpc_qa_team_v3(op,payload) $$;
revoke all on function public.qa_team_v3(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa_team_v3(text,jsonb) to authenticated;
CREATE TRIGGER kv3_242_no_public_room BEFORE INSERT OR UPDATE ON public.live_sessions FOR EACH ROW EXECUTE FUNCTION private.kv3_242_no_public_room();
CREATE TRIGGER kv3_282_guard BEFORE INSERT OR UPDATE ON public.live_sessions FOR EACH ROW EXECUTE FUNCTION private.kv3_282_guard();
CREATE TRIGGER kv3_26_answer_review_state AFTER INSERT ON public.quiz_answers FOR EACH ROW EXECUTE FUNCTION private.kv3_26_after_quiz_answer();
create policy kv3_qa23_preview on storage.objects as PERMISSIVE for SELECT to authenticated using (((bucket_id = 'course-media'::text) AND (split_part(name, '/'::text, 1) = 'qa23'::text) AND private.kv3_23_access(split_part(name, '/'::text, 2))));
create policy kv3_qa23_read on storage.objects as PERMISSIVE for SELECT to anon,authenticated using (((bucket_id = 'course-media'::text) AND (split_part(name, '/'::text, 1) = 'qa23'::text) AND (EXISTS ( SELECT
   FROM lesson_resources r
  WHERE ((r.storage_path = objects.name) AND (r.access_tier = 'free'::text) AND (r.status = 'active'::text) AND (r.correction_activity_id IS NULL) AND r.distribution_authorized AND (r.published_at <= now()) AND private.kv3_can_read_resource(r.id))))));
create policy kv3_qa23_remove_unused on storage.objects as PERMISSIVE for DELETE to authenticated using (((bucket_id = 'course-media'::text) AND (owner_id = (auth.uid())::text) AND private.kv3_23_unused(name)));
create policy kv3_qa23_upload on storage.objects as PERMISSIVE for INSERT to authenticated with check (((bucket_id = 'course-media'::text) AND (split_part(name, '/'::text, 1) = 'qa23'::text) AND (split_part(name, '/'::text, 3) = (auth.uid())::text) AND (name ~ '^qa23/[a-f0-9-]{36}/[a-f0-9-]{36}/[a-f0-9-]{36}[.](mp3|m4a|ogg|mp4|webm|pdf)$'::text) AND private.kv3_23_access(split_part(name, '/'::text, 2))));
create policy kv3_qa24_audio_insert on storage.objects as PERMISSIVE for INSERT to authenticated with check (((bucket_id = 'homework'::text) AND private.kv3_24_audio(name, true) AND (owner_id = (auth.uid())::text)));
create policy kv3_qa24_audio_read on storage.objects as PERMISSIVE for SELECT to authenticated using (((bucket_id = 'homework'::text) AND private.kv3_24_audio(name, false)));
create policy kv3_qa25_fav_delete on public.profile_media_favorites as PERMISSIVE for DELETE to authenticated using (private.can_act_as_profile(profile_id));
create policy kv3_qa25_fav_insert on public.profile_media_favorites as PERMISSIVE for INSERT to authenticated with check ((private.can_act_as_profile(profile_id) AND (EXISTS ( SELECT
   FROM profiles p
  WHERE ((p.id = profile_media_favorites.profile_id) AND (p.organization_id = profile_media_favorites.organization_id) AND (p.status = 'active'::text)))) AND private.kv3_25_public_recording(recording_id)));
create policy kv3_qa25_fav_read on public.profile_media_favorites as PERMISSIVE for SELECT to authenticated using ((private.can_act_as_profile(profile_id) AND (EXISTS ( SELECT
   FROM profiles p
  WHERE ((p.id = profile_media_favorites.profile_id) AND (p.organization_id = profile_media_favorites.organization_id) AND (p.status = 'active'::text))))));
create policy kv3_qa25_majliss_storage_guard on storage.objects as RESTRICTIVE for SELECT to anon,authenticated using (((bucket_id <> 'majliss-ingestion'::text) OR (owner_id = (auth.uid())::text) OR private.kv3_25_storage_visible(name)));
create policy kv3_qa25_recording_member_guard on public.majliss_recordings as RESTRICTIVE for SELECT to authenticated using ((private.kv3_25_public_recording(id) OR private.can_manage_learning(organization_id) OR ((upload_source = 'assistant_upload'::text) AND (uploaded_by = auth.uid()))));
create policy kv3_qa25_recording_public_guard on public.majliss_recordings as RESTRICTIVE for SELECT to anon using (private.kv3_25_public_recording(id));
create policy kv3_qa26_answer_delete_guard on public.quiz_answers as RESTRICTIVE for DELETE to authenticated using ((NOT private.kv3_26_registered_attempt(attempt_id)));
create policy kv3_qa26_answer_family_read on public.quiz_answers as PERMISSIVE for SELECT to authenticated using ((private.kv3_26_registered_attempt(attempt_id) AND private.kv3_26_attempt_read(attempt_id)));
create policy kv3_qa26_answer_insert_guard on public.quiz_answers as RESTRICTIVE for INSERT to authenticated with check ((NOT private.kv3_26_registered_attempt(attempt_id)));
create policy kv3_qa26_answer_read_guard on public.quiz_answers as RESTRICTIVE for SELECT to authenticated using (((NOT private.kv3_26_registered_attempt(attempt_id)) OR private.kv3_26_attempt_read(attempt_id)));
create policy kv3_qa26_answer_update_guard on public.quiz_answers as RESTRICTIVE for UPDATE to authenticated using ((NOT private.kv3_26_registered_attempt(attempt_id))) with check ((NOT private.kv3_26_registered_attempt(attempt_id)));
create policy kv3_qa26_attempt_delete_guard on public.quiz_attempts as RESTRICTIVE for DELETE to authenticated using ((NOT private.kv3_26_registered(quiz_id)));
create policy kv3_qa26_attempt_insert_guard on public.quiz_attempts as RESTRICTIVE for INSERT to authenticated with check ((NOT private.kv3_26_registered(quiz_id)));
create policy kv3_qa26_attempt_update_guard on public.quiz_attempts as RESTRICTIVE for UPDATE to authenticated using ((NOT private.kv3_26_registered(quiz_id))) with check ((NOT private.kv3_26_registered(quiz_id)));
create policy kv3_qa26_option_guard on public.quiz_options as RESTRICTIVE for SELECT to authenticated using (private.kv3_26_question_read(question_id));
create policy kv3_qa26_question_guard on public.quiz_questions as RESTRICTIVE for SELECT to authenticated using (private.kv3_26_quiz_read(quiz_id));
create policy kv3_qa26_quiz_guard on public.quizzes as RESTRICTIVE for SELECT to authenticated using (private.kv3_26_quiz_read(id));
create policy kv3_qa_granted_resources on public.lesson_resources as PERMISSIVE for SELECT to authenticated using (((correction_activity_id IS NULL) AND private.kv3_can_read_resource(id) AND private.is_organization_member(organization_id)));
create policy kv3_qa_member_resource_guard on public.lesson_resources as RESTRICTIVE for SELECT to authenticated using ((private.can_edit_lesson(lesson_id) OR private.kv3_can_read_resource(id)));
create policy kv3_qa_public_resource_guard on public.lesson_resources as RESTRICTIVE for SELECT to anon using (private.kv3_can_read_resource(id));
alter policy profile_media_progress_update on public.profile_media_progress using(private.can_act_as_profile(profile_id)) with check(actor_user_id=auth.uid() and private.can_act_as_profile(profile_id));
create policy kv3_note_org on public.lesson_notes as restrictive for all to authenticated
 using (user_id=auth.uid() and private.is_organization_member(organization_id))
 with check (user_id=auth.uid() and private.is_organization_member(organization_id) and exists(select from public.lessons l where l.id=lesson_notes.lesson_id and l.organization_id=lesson_notes.organization_id));
