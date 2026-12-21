-- Only inside an isolated restore transaction before ROLLBACK.
do $verify$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 a uuid;
begin
 if (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname in
 ('qa_study_v3','qa_team_v3','qa_classes_v3','qa26_catalog','qa26_submit','qa26_review_list','qa26_review_answer','qa27_center','qa28_admin','qa282_beta','qa29_feedback') and not prosecdef)<>11
 or exists(select from pg_class where relnamespace='private'::regnamespace and relname like 'kv3%' and relkind='r' and not relrowsecurity)
 then raise exception 'Contrôle des accès incomplet';end if;
 if (select count(*) from auth.users)<>3 or (select count(*) from public.lesson_notes)<>1 or
 (select count(*) from public.profile_session_progress)<>1 or (select count(*) from public.quiz_attempts)<>1
 or (select count(*) from public.quiz_questions)<>297 then raise exception 'Historique modifié';end if;
 select actor into strict a from private.kv3_23_staff where active and publisher and kind='teacher';
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 if (public.qa_team_v3()->>'publisher')::boolean is distinct from true
 or (public.qa28_admin('access')->>'admin')::boolean is distinct from false then raise exception 'Affectation incorrecte';end if;
 perform public.qa_classes_v3('list');
 reset role;
 perform set_config('request.jwt.claims','{}',true);
 set local role anon;
 if (select count(distinct external_url) from public.lesson_resources where organization_id=org and status='active' and resource_type='youtube' and distribution_authorized and access_tier='free')<>202 then raise exception '202 vidéos attendues';end if;
 reset role;
end $verify$;

-- Candidat public : exclusivement pour la copie restaurée locale et dans la transaction annulée.
do $public_verify$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 a uuid; c uuid; g uuid; first_id uuid; series_id uuid; subject_id uuid;
 dt timestamptz:=date_trunc('hour',now()+interval '400 days');
 payload jsonb; res jsonb;
begin
 if current_database() not like 'karanta_verification_%'
    or not coalesce(inet_server_addr()::text like '127.0.0.1%',false)
 then raise exception 'Cette recette doit être exécutée uniquement sur la restauration locale'; end if;
 select actor into strict a from private.kv3_23_staff where active and publisher and kind='teacher';
 select c0.id into strict c from public.courses c0 join public.books b on b.id=c0.book_id where b.title='Mukhtasar Al-Akhdari' and c0.organization_id=org;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 subject_id:=(public.qa28_admin('subject',jsonb_build_object('title','Recette locale '||gen_random_uuid()))->>'id')::uuid;
 if subject_id is null then raise exception 'Création de discipline refusée';end if;
 g:=(public.qa_classes_v3('create',jsonb_build_object('group','','title','Classe recette locale','course',c))->>'id')::uuid;
 payload:=jsonb_build_object('group',g,'start',dt,'minutes',60,'title','Cours recette locale','zone','Europe/Paris','count',3,'link','https://meet.google.com/abc-defg-hij');
 res:=public.qa_classes_v3('plan',payload);
 first_id:=(res->>'id')::uuid; series_id:=(res->>'series')::uuid;
 if first_id is null or series_id is null or (res->>'count')::int<>3 then raise exception 'Série non créée';end if;
 res:=public.qa_classes_v3('edit_series',payload||jsonb_build_object('lesson',first_id,'start',dt+interval '1 hour'));
 if (res->>'count')::int<>3 then raise exception 'Report de série incomplet';end if;
 res:=public.qa_classes_v3('stop_series',jsonb_build_object('group',g,'lesson',first_id));
 if (res->>'count')::int<>3 then raise exception 'Annulation de série incomplète';end if;
 reset role;
 perform set_config('request.jwt.claims','{}',true);
 if (select count(*) from public.live_sessions where recurrence_group_id=series_id and cohort_id=g and status='cancelled' and join_url is null)<>3
 then raise exception 'Protection ou annulation de série incomplète';end if;
 if (select count(*) from public.lesson_resources r join public.lessons l on l.id=r.lesson_id join public.courses c0 on c0.id=l.course_id where c0.slug='tafsir-du-coran-dalo' and c0.organization_id=org and r.status='active' and r.distribution_authorized and r.access_tier='free')<>135 then raise exception 'Tafsir incomplet';end if;
end
$public_verify$;
