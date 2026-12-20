-- Lecture seule, exécuter sous le rôle visiteur dans la QA.
begin read only;
set local role anon;
do $$
declare
 expected record;
 n integer;
 links integer;
 chapters_n integer;
begin
 for expected in select * from (values
 ('cbfcd804-4499-4def-9496-7485e3fae821'::uuid,57),
 ('152dae1f-3f6b-41af-a2e7-6ff10e120e01'::uuid,1),
 ('aff45b88-0d49-4573-a7c5-ce550d0efe2e'::uuid,1)
 ) b(id,total) loop
 select count(distinct s.id),count(distinct r.external_url),count(distinct c.id)
 into n,links,chapters_n from public.chapters c join public.lessons l on l.chapter_id=c.id
 join public.sessions s on s.lesson_id=l.id join public.lesson_resources r on r.session_id=s.id
 where c.book_id=expected.id and r.resource_type='youtube' and r.distribution_authorized
 and r.access_tier='free' and s.access_tier='free';
 if n<>expected.total or links<>expected.total or (n=57 and chapters_n<>6) then
 raise exception 'Écart catalogue %',expected.id; end if;
 end loop;
 if exists(select from public.lesson_resources where access_tier is distinct from 'free'
 or distribution_authorized is not true or status<>'active' or published_at is null
 or correction_activity_id is not null) then raise exception 'Ressource hors catalogue'; end if;
end $$;
rollback;
