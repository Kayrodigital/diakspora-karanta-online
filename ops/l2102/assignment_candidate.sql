-- Affectation autorisée pour la classe active et le seul professeur actif.
-- Exécuter dans la même transaction que les services et le catalogue validé.
do $assign$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 teaching_user uuid; teaching_profile uuid; class_id uuid; previous_teacher uuid;
begin
 if current_setting('karanta.release_stage',true) is distinct from 'assign_teacher_publisher' then raise exception 'Affectation non confirmée';end if;
 select c.id,c.teacher_id into strict class_id,previous_teacher from public.cohorts c
 where c.organization_id=org and c.status='active' for update;
 select m.user_id into strict teaching_user from public.organization_memberships m
 where m.organization_id=org and m.role='teacher' and m.status='active' for update;
 select p.id into strict teaching_profile from public.profiles p where p.organization_id=org
 and p.auth_user_id=teaching_user and p.status='active' for update;
 if previous_teacher is not null and previous_teacher<>teaching_profile then raise exception 'Autre professeur déjà affecté';end if;
 if exists(select from public.cohort_memberships where cohort_id=class_id and role='teacher' and user_id<>teaching_user and status='active') then raise exception 'Plusieurs professeurs';end if;
 update public.cohorts set teacher_id=teaching_profile where id=class_id and teacher_id is null;
 if not exists(select from public.cohort_memberships where organization_id=org and cohort_id=class_id and user_id=teaching_user and role='teacher' and status='active') then raise exception 'Affectation M4 absente';end if;
 insert into private.kv3_workspace values(org,class_id);
 insert into private.kv3_24_groups(id) values(class_id);
 insert into private.kv3_23_staff(actor,cohort,kind,publisher) values(teaching_user,class_id,'teacher',true);
 -- Indexer les livres publiés sans modifier leur contenu ni ouvrir leurs droits de lecture.
 insert into private.kv3_23_books(id,cohort,subject,title,items,stage,live)
 select b.id,class_id,b.subject_id,b.title,
 jsonb_agg(jsonb_build_object('id',s.id,'title',s.title,'summary',coalesce(s.summary,''),'chapter',ch.title,'files','[]'::jsonb) order by ch.order_index,l.order_index,s.order_index,s.id),
 'published',1
 from public.books b join public.courses cr on cr.book_id=b.id and cr.organization_id=org
 join public.chapters ch on ch.book_id=b.id and ch.organization_id=org
 join public.lessons l on l.chapter_id=ch.id and l.course_id=cr.id and l.organization_id=org
 join public.sessions s on s.lesson_id=l.id and s.organization_id=org
 where b.organization_id=org and b.status='published' and cr.status='published' and ch.status='published' and l.status='published' and s.status='published'
 and (exists(select from public.course_cohorts cc where cc.organization_id=org and cc.cohort_id=class_id and cc.course_id=cr.id)
 or b.metadata->>'release_import'='karanta-v3-l2101-draft-catalogue')
 group by b.id;
 insert into private.kv3_23_scope(actor,book)
 select distinct teaching_user,w.id from private.kv3_23_books w join public.courses cr on cr.book_id=w.id and cr.organization_id=org
 join public.course_cohorts cc on cc.course_id=cr.id and cc.cohort_id=class_id and cc.organization_id=org
 where w.cohort=class_id and cr.status='published';
 if not found then raise exception 'Aucun livre attribué'; end if;
end $assign$;
