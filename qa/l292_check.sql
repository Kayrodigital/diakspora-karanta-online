begin;
do $$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
  rec record; learner uuid; profile uuid; teacher uuid; other uuid; admin uuid; note_id uuid; p uuid; denied boolean;
begin
  if (select count(*) from public.lesson_resources r join public.sessions s on s.id=r.session_id join public.lessons l on l.id=s.lesson_id where r.organization_id=org and r.status='active' and r.distribution_authorized and r.access_tier='free' and r.resource_type='youtube' and l.content->>'import_key' like 'l292-youtube-%')<>8 then raise exception 'Huit videos gratuites attendues';end if;
  if (select count(*) from public.lesson_resources r join public.sessions s on s.id=r.session_id where r.organization_id=org and r.status='active' and r.distribution_authorized and r.access_tier='free' and r.resource_type='youtube' and s.status='published')<>67 then raise exception '67 videos gratuites attendues';end if;
  for rec in select c.title,c.id,c.book_id from public.courses c where c.organization_id=org and c.title in ('Nahou Al-Wadih','Hidayat al-Mustafid fi Ahkam at-Tajwid') loop
    if (select count(*) from public.lessons l join public.sessions s on s.lesson_id=l.id join public.lesson_resources r on r.session_id=s.id where l.course_id=rec.id and r.resource_type='youtube' and s.status='published' and r.status='active')<>5 then raise exception 'Cinq seances';end if;
    if (select jsonb_array_length(items) from private.qa23_books where id=rec.book_id)<>5 then raise exception 'Cinq seances equipe';end if;
  end loop;
  if not exists(select from public.sessions where id='29ef7720-b920-4e7e-a3ad-61bee1112768' and title='La phrase complète — explication par l’Imam Ba') or
     not exists(select from public.sessions where id='31fe5d43-a524-4281-8b05-8ed232034c51' and title='Introduction au tajwid — explication par l’Imam Ba') then raise exception 'Premieres lecons modifiees';end if;
  select lp.user_id,lp.profile_id into strict learner,profile from public.learner_profiles lp join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups g on g.id=lm.cohort_id where g.pilot and lm.status='active';
  select s.actor into strict teacher from private.qa23_staff s where kind='teacher' and active;
  select m.user_id into strict admin from public.organization_memberships m where m.organization_id=org and m.role='admin' and m.status='active';
  select s.id,s.lesson_id,r.id as resource into strict rec from public.sessions s join public.lessons l on l.id=s.lesson_id join public.lesson_resources r on r.session_id=s.id where l.content->>'import_key'='l292-youtube-KVucz1STlp4' and s.organization_id=org;
  set local role anon;
  if not exists(select from public.lesson_resources where id=rec.resource and external_url='https://youtu.be/KVucz1STlp4') then raise exception 'Ressource anonyme non lisible';end if;
  reset role;set local role authenticated;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',learner,'role','authenticated')::text,true);
  perform public.qa_study_v3(profile,'position',rec.id,rec.resource,42);
  if not exists(select from jsonb_array_elements(public.qa_study_v3(profile,'list')) x where x->>'session_id'=rec.id::text and (x->>'seconds')::int=42) then raise exception 'Reprise video';end if;
  insert into public.profile_session_progress(organization_id,profile_id,session_id,status) values(org,profile,rec.id,'in_progress') returning id into p;
  update public.profile_session_progress set status='completed' where id=p;
  if not exists(select from public.profile_session_progress where id=p and status='completed') then raise exception 'Progression';end if;
  insert into public.lesson_notes(organization_id,user_id,lesson_id,body) values(org,learner,rec.lesson_id,'Test L292 rollback') returning id into note_id;
  if not exists(select from public.lesson_notes where id=note_id and body='Test L292 rollback') then raise exception 'Note';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',teacher,'role','authenticated')::text,true);
  if exists(select from public.lesson_notes where id=note_id) then raise exception 'Note privee exposee';end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
  if not (public.qa28_admin('access')->>'admin')::boolean then raise exception 'Admin';end if;
  reset role;
end$$;
rollback;
select 'PASS L292 : 67 videos, 5 + 5, premieres lecons preservees, reprise, progression, note privee' as result;
