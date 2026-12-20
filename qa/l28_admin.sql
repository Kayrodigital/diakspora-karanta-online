-- QA only. No auth account or credential operations.
do $$begin if not exists(select from private.qa24_groups g join public.cohorts c on c.id=g.id where g.pilot and c.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee') then raise exception 'QA uniquement';end if;end$$;
create table private.qa28_log(
 id uuid primary key default gen_random_uuid(), at timestamptz not null default clock_timestamp(),
 actor uuid not null, action text not null, target uuid not null, label text not null,
 before_data jsonb, after_data jsonb);
create index qa28_log_time on private.qa28_log(at desc);
create table private.qa28_queue(
 id uuid primary key default gen_random_uuid(),book uuid not null references private.qa23_books,
 rev integer not null, author uuid not null, created timestamptz not null default now(),
 old_value jsonb not null,new_value jsonb not null);
create unique index qa28_one on private.qa28_queue(book);
alter table private.qa28_log enable row level security;
alter table private.qa28_queue enable row level security;
revoke all on private.qa28_log,private.qa28_queue from public,anon,authenticated;

create function private.qa28_nodes(bid uuid) returns jsonb language sql stable set search_path='' as $$
 with b as (select w.id,w.title,w.subject from private.qa23_books w join public.books b on b.id=w.id
 where w.id=bid and b.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee'),
 ch as (select c.* from public.chapters c join b on b.id=c.book_id where c.organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee'),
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
$$;
revoke all on function private.qa28_nodes(uuid) from public,anon,authenticated;
create function private.qa28_admin(op text,p jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee'; a uuid:=auth.uid(); pilot uuid;
 manager boolean; teacher boolean; target_id uuid:=(p->>'id')::uuid; uid uuid:=(p->>'user')::uuid;
 bid uuid:=(p->>'book')::uuid; dest uuid; n jsonb; other jsonb; old jsonb; val jsonb; nodes jsonb;
 w private.qa23_books; req private.qa28_queue; k text; label text; title text:=btrim(p->>'title'); state text:=p->>'status';
 role_name text:=p->>'role'; idx int; j int; prev int; nxt int; item jsonb; details jsonb; queue jsonb; sid uuid;
begin
 select c.id into strict pilot from private.qa24_groups g join public.cohorts c on c.id=g.id where g.pilot and c.organization_id=org;
 if a is null or not exists(select from public.profiles where organization_id=org and auth_user_id=a and status='active') then raise exception 'Accès refusé' using errcode='42501';end if;
 manager:=exists(select from public.organization_memberships where user_id=a and organization_id=org and role in('owner','admin') and status='active');
 teacher:=coalesce((private.qa23_member()).kind='teacher',false);
 if op='access' then return jsonb_build_object('admin',manager);end if;
 if not manager and not(teacher and op in('queue','approve','reject')) then raise exception 'Accès refusé' using errcode='42501';end if;
 if op in('list','queue') then
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'book',q.book,'title',b.title,'old',q.old_value,'next',q.new_value,'created',q.created,'stale',q.rev<>b.rev or b.stage<>'published') order by q.created),'[]') into queue
 from private.qa28_queue q join private.qa23_books b on b.id=q.book and b.cohort=pilot
 where manager or (teacher and private.qa23_access(b.id::text) and exists(select from public.courses c where c.book_id=b.id and c.organization_id=org and private.can_teach_course(c.id)));
 if op='queue' then return queue;end if;
 return jsonb_build_object('actor',a,'queue',queue,
 'people',coalesce((select jsonb_agg(jsonb_build_object('id',pr.auth_user_id,'name',pr.full_name,'staff',st.kind,'enabled',st.active,
 'roles',coalesce((select jsonb_object_agg(m.role,m.status) from public.organization_memberships m where m.user_id=pr.auth_user_id and m.organization_id=org),'{}')) order by pr.full_name)
 from public.profiles pr left join private.qa23_staff st on st.actor=pr.auth_user_id and st.cohort=pilot
 where pr.organization_id=org and pr.status='active' and pr.auth_user_id is not null),'[]'),
 'subjects',(select jsonb_agg(jsonb_build_object('id',id,'name',name) order by order_index,name) from public.subjects where organization_id=org and status='published'),
 'books',(select jsonb_agg(jsonb_build_object('id',b.id,'title',b.title,'subject',b.subject,'stage',b.stage,'rev',b.rev,'course',c.id,'count',jsonb_array_length(b.items)) order by b.title)
 from private.qa23_books b left join public.courses c on c.book_id=b.id and c.organization_id=org where b.cohort=pilot),
 'enrollments',coalesce((select jsonb_agg(jsonb_build_object('user',user_id,'course',course_id,'status',status)) from public.course_enrollments where organization_id=org),'[]'),
 'grants',coalesce((select jsonb_agg(jsonb_build_object('user',g.user_id,'resource',g.resource_id,'until',g.ends_at)) from private.qa_resource_grants g join public.lesson_resources r on r.id=g.resource_id where r.organization_id=org and g.revoked_at is null and g.ends_at>now()),'[]'),
 'history',coalesce((select jsonb_agg(x order by x.at desc) from (
 select z.*,pr.full_name as name from (
 select h.at,h.actor,h.action,h.label,h.before_data as old,h.after_data as next from private.qa28_log h
 union all select l.at,l.actor,'équipe · '||l.stage,b.title||' · v'||l.rev,null,null from private.qa23_log l join private.qa23_books b on b.id=l.book and b.cohort=pilot
 ) z left join public.profiles pr on pr.auth_user_id=z.actor and pr.organization_id=org order by z.at desc limit 100)x),'[]'));
 end if;
 if op='nodes' then
 if not exists(select from private.qa23_books where id=bid and cohort=pilot) then raise exception 'Livre inaccessible';end if;
 return private.qa28_nodes(bid);end if;
 if op in('role','staff','enroll','grant','revoke') then
 select full_name into strict label from public.profiles where auth_user_id=uid and organization_id=org and status='active' for update;
 if op in('role','staff') then
 if uid=a or exists(select from public.organization_memberships where user_id=uid and organization_id=org and role in('admin','owner')) then raise exception 'Compte protégé' using errcode='42501';end if;
 if state is null or state not in('active','suspended') then raise exception 'État invalide';end if;
 if op='role' then
 if role_name is null or role_name not in('learner','parent','teacher') then raise exception 'Rôle protégé' using errcode='42501';end if;
 select jsonb_build_object('role',role,'status',status) into old from public.organization_memberships where organization_id=org and user_id=uid and role=role_name;
 if old is null and (state<>'active' or role_name='teacher' or exists(select from private.qa23_staff where actor=uid) or
 (role_name='parent' and not exists(select from public.family_relationships where organization_id=org and parent_user_id=uid and status='active'))) then raise exception 'Affectation préalable requise';end if;
 insert into public.organization_memberships(organization_id,user_id,role,status,invited_by) values(org,uid,role_name,state,a)
 on conflict(organization_id,user_id,role) do update set status=excluded.status,updated_at=now();
 if role_name='learner' and state='suspended' then
 update private.qa_resource_grants g set revoked_at=now() from public.lesson_resources r
 where g.resource_id=r.id and r.organization_id=org and g.user_id=uid and g.revoked_at is null;
 end if;
 val:=jsonb_build_object('role',role_name,'status',state);
 else
 select jsonb_build_object('staff',kind,'active',active) into strict old from private.qa23_staff where actor=uid and cohort=pilot and kind='assistant';
 update private.qa23_staff set active=state='active' where actor=uid and cohort=pilot and kind='assistant';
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
 select jsonb_build_object('until',ends_at,'revoked',revoked_at) into old from private.qa_resource_grants where user_id=uid and resource_id=target_id;
 if op='grant' then
 if coalesce(p->>'days','') not in('1','7','30') then raise exception 'Durée invalide';end if;
 insert into private.qa_resource_grants(resource_id,user_id,starts_at,ends_at,revoked_at) values(target_id,uid,now(),now()+make_interval(days=>(p->>'days')::int),null)
 on conflict(resource_id,user_id) do update set starts_at=excluded.starts_at,ends_at=excluded.ends_at,revoked_at=null;
 else update private.qa_resource_grants set revoked_at=now() where resource_id=target_id and user_id=uid and revoked_at is null;
 if not found then raise exception 'Accès absent';end if;end if;
 select jsonb_build_object('until',ends_at,'revoked',revoked_at) into val from private.qa_resource_grants where user_id=uid and resource_id=target_id;
 end if;end if;
 elsif op in ('subject','draft') then
 if coalesce(length(title),0) not between 2 and 120 then raise exception 'Titre invalide';end if;
 if op='subject' then
 if target_id is null then
 insert into public.subjects(organization_id,name,slug,status,order_index) select org,title,'qa-'||gen_random_uuid(),'published',coalesce(max(order_index),0)+1 from public.subjects where organization_id=org returning id into target_id;
 else select to_jsonb(name) into strict old from public.subjects where id=target_id and organization_id=org and status='published' for update;
 update public.subjects set name=title,updated_at=now() where id=target_id;end if;
 else
 if not exists(select from public.subjects where id=target_id and organization_id=org and status='published') then raise exception 'Discipline invalide';end if;
 if not exists(select from private.qa23_staff st join public.organization_memberships m on m.user_id=st.actor and m.organization_id=org and m.role='teacher' and m.status='active' where st.actor=uid and st.cohort=pilot and st.active and st.kind='teacher') then raise exception 'Professeur actif requis';end if;
 insert into private.qa23_books(id,cohort,subject,title) values(gen_random_uuid(),pilot,target_id,title) returning id into target_id;
 insert into private.qa23_scope(actor,book) values(uid,target_id);
 end if;
 label:=title;val:=jsonb_build_object('title',title,'teacher',uid);
 elsif op in('propose','approve','reject','withdraw') then
 if op<>'propose' then
 select * into strict req from private.qa28_queue where id=target_id for update;
 bid:=req.book;
 if op in('approve','reject') and (not teacher or not private.qa23_access(bid::text) or req.author=a or not exists(select from public.courses c where c.book_id=bid and c.organization_id=org and private.can_teach_course(c.id))) then raise exception 'Professeur affecté requis' using errcode='42501';end if;
 end if;
 select * into strict w from private.qa23_books where id=bid and cohort=pilot for update;
 label:=w.title;
 if op in('reject','withdraw') then
 if op='reject' and coalesce(length(btrim(p->>'reason')),0) not between 2 and 500 then raise exception 'Motif requis';end if;
 old:=req.new_value;val:=jsonb_build_object('reason',p->>'reason');delete from private.qa28_queue where id=req.id;
 else
 if w.stage<>'published' or w.rev is distinct from (case when op='propose' then (p->>'rev')::int else req.rev end) then raise exception 'Version modifiée, actualisez';end if;
 if not exists(select from private.qa23_scope sc join private.qa23_staff st on st.actor=sc.actor and st.cohort=w.cohort
 join public.organization_memberships m on m.user_id=st.actor and m.organization_id=org and m.role='teacher' and m.status='active'
 where sc.book=bid and st.active and st.kind='teacher' and st.actor<>a and op='propose') and op='propose' then raise exception 'Professeur affecté requis';end if;
 nodes:=private.qa28_nodes(bid);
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
 insert into private.qa28_queue(book,rev,author,old_value,new_value) values(bid,w.rev,a,n,val) returning id into target_id;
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
 if val->>'tier'<>n->>'tier' then update private.qa_resource_grants set revoked_at=now() where resource_id=sid and revoked_at is null;end if;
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
 update private.qa23_books set items=w.items,title=w.title,rev=w.rev+1,live=w.rev+1 where id=bid;
 delete from private.qa28_queue where id=req.id;
 end if;end if;
 else raise exception 'Action refusée' using errcode='42501';end if;
 insert into private.qa28_log(actor,action,target,label,before_data,after_data) values(a,op,target_id,label,old,val);
 return jsonb_build_object('ok',true,'id',target_id);
end$$;
revoke all on function private.qa28_admin(text,jsonb) from public,anon,authenticated;
grant execute on function private.qa28_admin(text,jsonb) to authenticated;
create function public.qa28_admin(op text default 'list',p jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select private.qa28_admin(op,p)$$;
revoke all on function public.qa28_admin(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa28_admin(text,jsonb) to authenticated;
