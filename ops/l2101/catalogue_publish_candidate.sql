-- Candidate L2.10.1 — publication distincte après vérification de la diffusion.
-- Validation utilisateur du 20/12/2026 : dix vidéos gratuites en production.
-- Ne pas exécuter avant import en brouillon, sauvegarde vérifiée, assignations
-- réelles et recette de production. Transaction obligatoire, pas de promotion Vercel.
do $publication$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 marker constant text:='karanta-v3-l2101-draft-catalogue';
 v_book_ids uuid[]; v_resource_ids uuid[]; v_session_ids uuid[]; v_lesson_ids uuid[]; v_chapter_ids uuid[]; v_subject_ids uuid[];
 v_course_ids uuid[];
begin
 if current_setting('karanta.release_stage',true) is distinct from 'publish_catalogue_confirmed' then raise exception 'Publication non confirmée'; end if;
 perform pg_advisory_xact_lock(hashtext(marker),hashtext(org::text));
 select array_agg(b.id),array_agg(distinct b.subject_id) into v_book_ids,v_subject_ids from public.books b where b.organization_id=org and b.metadata->>'release_import'=marker and b.status='draft' and b.title in ('Nahou Al-Wadih','Hidayat al-Mustafid fi Ahkam at-Tajwid');
 if coalesce(cardinality(v_book_ids),0)<>2 or coalesce(cardinality(v_subject_ids),0)<>2 then raise exception 'Deux livres et disciplines attendus';end if;
 select array_agg(c.id) into v_course_ids from public.courses c where c.organization_id=org and c.book_id=any(v_book_ids) and c.status='draft';
 if coalesce(cardinality(v_course_ids),0)<>2 then raise exception 'Deux cours brouillons attendus';end if;
 select array_agg(ch.id) into v_chapter_ids from public.chapters ch where ch.organization_id=org and ch.book_id=any(v_book_ids) and ch.status='draft';
 select array_agg(l.id) into v_lesson_ids from public.lessons l where l.organization_id=org and l.chapter_id=any(v_chapter_ids) and l.course_id=any(v_course_ids) and l.status='draft';
 select array_agg(s.id) into v_session_ids from public.sessions s where s.organization_id=org and s.lesson_id=any(v_lesson_ids) and s.status='draft' and s.access_tier='free';
 if coalesce(cardinality(v_chapter_ids),0)<>4 or coalesce(cardinality(v_lesson_ids),0)<>10 or coalesce(cardinality(v_session_ids),0)<>10 then raise exception 'Hiérarchie inattendue';end if;
 -- Vérification de la correspondance exacte des dix liens et des deux livres.
 with expected(title,url) as (values
   ('Hidayat al-Mustafid fi Ahkam at-Tajwid','https://youtu.be/801zJA0dP0Y'),
   ('Hidayat al-Mustafid fi Ahkam at-Tajwid','https://youtu.be/r_mB4U4JCO4'),
   ('Hidayat al-Mustafid fi Ahkam at-Tajwid','https://youtu.be/yrLps8_MMrA'),
   ('Hidayat al-Mustafid fi Ahkam at-Tajwid','https://youtu.be/d1uYrqNc6CE'),
   ('Hidayat al-Mustafid fi Ahkam at-Tajwid','https://youtu.be/BRzcmhv5tYo'),
   ('Nahou Al-Wadih','https://youtu.be/xmiV_m-s3YI'),
   ('Nahou Al-Wadih','https://youtu.be/KVucz1STlp4'),
   ('Nahou Al-Wadih','https://youtu.be/mF7DQRTRoiU'),
   ('Nahou Al-Wadih','https://youtu.be/WzsD4TPtzvY'),
   ('Nahou Al-Wadih','https://youtu.be/NKZanADPS-E')
 ), found as (
 select r.id,b.title,r.external_url as url
 from public.lesson_resources r join public.sessions s on s.id=r.session_id and s.organization_id=org
 join public.lessons l on l.id=s.lesson_id and l.organization_id=org and r.lesson_id=l.id
 join public.chapters ch on ch.id=l.chapter_id and ch.organization_id=org
 join public.books b on b.id=ch.book_id and b.organization_id=org
 where r.organization_id=org and s.id=any(v_session_ids) and b.id=any(v_book_ids) and r.resource_type='youtube' and r.status='processing' and r.distribution_authorized is false and r.access_tier='free' and r.allow_download is false
 )
 select array_agg(f.id) into v_resource_ids from found f join expected e on e.title=f.title and e.url=f.url;
 if coalesce(cardinality(v_resource_ids),0)<>10 or (select count(*) from public.lesson_resources r where r.organization_id=org and r.session_id=any(v_session_ids))<>10 then raise exception 'Ressources inattendues';end if;
 -- Statuts changés sur les identifiants sélectionnés uniquement ; pas de suppression.
 update public.subjects set status='published' where organization_id=org and id=any(v_subject_ids) and status='draft';
 update public.books set status='published',published_at=now() where organization_id=org and id=any(v_book_ids) and status='draft';
 update public.courses set status='published',published_at=now() where organization_id=org and id=any(v_course_ids) and status='draft';
 update public.chapters set status='published',published_at=now() where organization_id=org and id=any(v_chapter_ids) and status='draft';
 update public.lessons set status='published',is_preview=true where organization_id=org and id=any(v_lesson_ids) and status='draft';
 update public.sessions set status='published',published_at=now() where organization_id=org and id=any(v_session_ids) and status='draft';
 update public.lesson_resources set status='active',distribution_authorized=true,published_at=now(),license_type='youtube_embed_pending_editorial_approval' where organization_id=org and id=any(v_resource_ids) and status='processing';
 if (select count(*) from public.lesson_resources r where r.organization_id=org and r.id=any(v_resource_ids) and r.status='active' and r.distribution_authorized is true and r.access_tier='free')<>10 then raise exception 'Publication incomplète';end if;
end
$publication$;
