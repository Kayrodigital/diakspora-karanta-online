-- Lot L2.9.2 : huit ressources gratuites, uniquement dans la QA.
-- Les intitulés sans description sont volontairement numérotés.
do $$
declare
 org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 pilot uuid; owner_id uuid; cr record; v record; ch uuid; lesson uuid; sess uuid;
 chapter_title constant text:='Leçons 2 à 5 — الدروس من ٢ إلى ٥';
 summary text; full_title text; arabic text; snapshot jsonb;
begin
 select c.id into strict pilot from private.qa24_groups g join public.cohorts c on c.id=g.id where g.pilot and c.organization_id=org;
 select m.user_id into strict owner_id from public.organization_memberships m join auth.users u on u.id=m.user_id where m.organization_id=org and m.role='admin' and m.status='active' and u.email_confirmed_at is not null;
 for cr in select c.id,c.title,c.book_id,w.items,w.rev,w.live,w.stage
   from public.courses c join private.qa23_books w on w.id=c.book_id and w.cohort=pilot
   where c.organization_id=org and c.status='published' and c.title in ('Nahou Al-Wadih','Hidayat al-Mustafid fi Ahkam at-Tajwid')
 loop
   if cr.stage<>'published' or cr.rev<>cr.live or jsonb_array_length(cr.items)<>1 or
      exists(select from private.qa28_queue where book=cr.book_id) or
      (select count(*) from public.chapters where book_id=cr.book_id and organization_id=org)<>1 or
      (select count(*) from public.lessons where course_id=cr.id and organization_id=org)<>1
   then raise exception 'Etat initial inattendu pour %',cr.title; end if;
   -- Ne jamais remplacer la première leçon, son identifiant ou ses notes.
   if not exists(select from public.lesson_resources r join public.sessions s on s.id=r.session_id join public.lessons l on l.id=s.lesson_id
      where l.course_id=cr.id and r.organization_id=org and r.status='active' and r.distribution_authorized is true and r.external_url=
      case when cr.title='Nahou Al-Wadih' then 'https://youtu.be/xmiV_m-s3YI' else 'https://youtu.be/801zJA0dP0Y' end)
   then raise exception 'Premiere lecon introuvable';end if;
   insert into public.chapters(book_id,organization_id,title,description,order_index,status,published_at)
     values(cr.book_id,org,chapter_title,'Suite des enseignements vidéo dans leur ordre de diffusion.',1,'published',now()) returning id into ch;
   snapshot:=cr.items;
   for v in select * from (values
     ('Nahou Al-Wadih',2,'KVucz1STlp4',548,'nahou al wadih 2'),
     ('Nahou Al-Wadih',3,'mF7DQRTRoiU',550,'nahou3'),
     ('Nahou Al-Wadih',4,'WzsD4TPtzvY',713,'Nahou al Wadih 4'),
     ('Nahou Al-Wadih',5,'NKZanADPS-E',569,'Cours Nahou Al Wadih'),
     ('Hidayat al-Mustafid fi Ahkam at-Tajwid',2,'r_mB4U4JCO4',591,'Tajwid — Leçon 2'),
     ('Hidayat al-Mustafid fi Ahkam at-Tajwid',3,'yrLps8_MMrA',944,'tajwid 3'),
     ('Hidayat al-Mustafid fi Ahkam at-Tajwid',4,'d1uYrqNc6CE',774,'Tajwid 4'),
     ('Hidayat al-Mustafid fi Ahkam at-Tajwid',5,'BRzcmhv5tYo',452,'Cours de Iqlab')
   ) as x(course,num,video,seconds,source) where x.course=cr.title order by x.num
   loop
     if exists(select from public.lesson_resources where organization_id=org and external_url like '%'||v.video||'%') then raise exception 'Doublon %',v.video;end if;
     arabic:=case v.num when 2 then 'الدرس الثاني' when 3 then 'الدرس الثالث' when 4 then 'الدرس الرابع' else 'الدرس الخامس' end;
     if cr.title='Nahou Al-Wadih' then
       full_title:='Nahou Al-Wadih : leçon '||v.num||' — النحو الواضح، '||arabic;
       summary:='Cours de grammaire arabe de l’Imam Ba. Regardez la leçon et relevez les règles et exemples dans votre cahier.';
     elsif v.num=5 then
       full_title:='Tajwid : leçon 5 · Iqlab — الإقلاب';
       arabic:='الدرس الخامس: الإقلاب';
       summary:='Cours de tajwid de l’Imam Ba consacré à l’Iqlab (الإقلاب). Écoutez les explications et notez les exemples de récitation.';
     else
       full_title:='Tajwid : leçon '||v.num||' — التجويد، '||arabic;
       summary:='Cours de tajwid de l’Imam Ba. Écoutez les explications et notez les règles et exemples présentés.';
     end if;
     insert into public.lessons(organization_id,course_id,chapter_id,title,summary,content,lesson_type,status,is_preview,order_index,duration_minutes)
       values(org,cr.id,ch,full_title,summary,jsonb_build_object('import_key','l292-youtube-'||v.video,'arabic_title',arabic,'youtube_title',v.source,'title_review_pending',v.video<>'BRzcmhv5tYo'),'on_demand','published',true,v.num-2,ceil(v.seconds/60.0)::int)
       returning id into lesson;
     insert into public.sessions(organization_id,lesson_id,title,summary,source_title,order_index,status,access_tier,duration_minutes,published_at,requires_validation,learning_points,reflection_questions)
       values(org,lesson,full_title,summary,v.source,0,'published','free',ceil(v.seconds/60.0)::int,now(),false,'[]'::jsonb,'[]'::jsonb) returning id into sess;
     insert into public.lesson_resources(organization_id,lesson_id,session_id,title,description,order_index,resource_type,source_type,source_name,external_url,author_name,provenance,license_type,distribution_authorized,access_tier,status,allow_download,duration_seconds,published_at)
       values(org,lesson,sess,'Vidéo — '||full_title,'Enseignement vidéo de l’Imam Ba.',0,'youtube','youtube',cr.title,'https://youtu.be/'||v.video,'Imam Ba','Lien YouTube communiqué et autorisé pour la bêta gratuite QA (L2.9.2). Chaîne Fédération Diakspora. Titre source : '||v.source,'youtube_embed_pending_editorial_approval',true,'free','active',false,v.seconds,now());
     snapshot:=snapshot||jsonb_build_array(jsonb_build_object('id',sess,'title',full_title,'chapter',chapter_title,'summary',summary,'files','[]'::jsonb));
   end loop;
   update private.qa23_books set items=snapshot,rev=rev+1,live=rev+1 where id=cr.book_id and rev=cr.rev and live=cr.live and stage='published';
   if not found then raise exception 'Version equipe modifiee';end if;
   insert into private.qa28_log(actor,action,target,label,before_data,after_data) values(owner_id,'import QA',cr.book_id,'L2.9.2 · import autorisé par le responsable (migration)',jsonb_build_object('seances',1,'rev',cr.rev),jsonb_build_object('seances',5,'rev',cr.rev+1));
 end loop;
 if (select count(*) from public.lessons where organization_id=org and content->>'import_key' like 'l292-youtube-%')<>8 then raise exception 'Import incomplet';end if;
end$$;
