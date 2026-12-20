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
 if (select count(distinct external_url) from public.lesson_resources where organization_id=org and status='active' and resource_type='youtube' and distribution_authorized and access_tier='free')<>67 then raise exception '67 vidéos attendues';end if;
 reset role;
end $verify$;
